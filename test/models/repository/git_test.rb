require "test_helper"

class Repository::GitTest < ActiveSupport::TestCase
  test "builds a commit with plumbing on a bare repository" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "trunk")

      blob = git.hash_object("hello\n")
      tree = git.mktree([Repository::Git::Entry.new(mode: "100644", type: "blob", sha: blob, name: "a file.txt")])
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      commit = git.commit_tree(tree, message: "Initial commit", author: person, committer: person)
      git.create_ref("refs/heads/trunk", commit)

      assert_equal commit, git.resolve("trunk")
      assert_equal ["a file.txt"], git.ls_tree(commit).map(&:name)
      assert_equal "hello\n", git.cat_blob(blob)
    end
  end

  test "resolve returns nil for a missing branch" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")

      assert_nil git.resolve("main")
    end
  end

  test "create_ref refuses to overwrite an existing branch" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      tree = git.mktree([])
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      first = git.commit_tree(tree, message: "one", author: person, committer: person)
      git.create_ref("refs/heads/main", first)

      assert_raises(Repository::Git::Error) { git.create_ref("refs/heads/main", first) }
    end
  end

  test "reads trees, paths, branches, tags and commits for the code view" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      blob = git.hash_object("hi\n")
      inner = git.mktree([Repository::Git::Entry.new(mode: "100644", type: "blob", sha: blob, name: "user.rb")])
      root = git.mktree([Repository::Git::Entry.new(mode: "040000", type: "tree", sha: inner, name: "app"), Repository::Git::Entry.new(mode: "100644", type: "blob", sha: blob, name: "README.md")])
      first = git.commit_tree(root, message: "Initial commit", author: person, committer: person)
      second = git.commit_tree(root, message: "Second", author: person, committer: person, parents: [first])
      git.create_ref("refs/heads/main", second)
      git.create_ref("refs/heads/feature", first)

      assert_equal %w[README.md app], git.tree_at(second, nil).map(&:name)
      assert_equal ["user.rb"], git.tree_at(second, "app").map(&:name)
      assert_nil git.tree_at(second, "README.md")
      assert_nil git.tree_at(second, "missing")
      assert_equal %w[README.md app/user.rb], git.paths(second)
      assert_equal %w[feature main], git.branches
      assert_equal 0, git.tags_count
      assert_equal 2, git.commit_count(second)

      commit = git.last_commit(second)
      assert_equal ["Second", "Ada", "ada@example.com", second.first(7)], [commit.subject, commit.author_name, commit.author_email, commit.short_sha]
      assert_equal "Initial commit", git.last_commit(second, "app").subject
    end
  end

  test "size_bytes counts loose and packed objects" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      assert_equal 0, git.size_bytes

      git.hash_object("x" * 10_000)
      assert_operator git.size_bytes, :>, 0
    end
  end

  test "archive streams a commit and rejects unknown formats" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      tree = git.mktree([Repository::Git::Entry.new(mode: "100644", type: "blob", sha: git.hash_object("hi\n"), name: "a.txt")])
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      commit = git.commit_tree(tree, message: "Initial commit", author: person, committer: person)

      zip = +""
      git.archive(commit, format: "zip", prefix: "x-main/") { |chunk_| zip << chunk_ }

      assert zip.start_with?("PK")
      assert_includes zip, "x-main/a.txt"
      assert_raises(ArgumentError) { git.archive(commit, format: "rar", prefix: "x/") { } }
      assert_raises(Repository::Git::Error) { git.archive("0" * 40, format: "zip", prefix: "x/") { } }
    end
  end
end
