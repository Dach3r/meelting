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

  test "logs a range and the authors since a time" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      tree = git.mktree([])
      ada = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      grace = Repository::Git::Identity.new(name: "Grace", email: "grace@example.com")
      first = git.commit_tree(tree, message: "one", author: ada, committer: ada)
      second = git.commit_tree(tree, message: "two", author: grace, committer: grace, parents: [first])

      assert_equal [%w[two Grace]], git.log("#{first}..#{second}", limit: 3).map { |commit_| [commit_.subject, commit_.author_name] }
      assert_equal %w[Grace Ada], git.authored_since(second, 1.day.ago).map(&:last)
      assert_empty git.authored_since(second, 1.day.from_now)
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
      assert_equal [["feature", :branch, first], ["main", :branch, second]], git.refs.map { |ref_| [ref_.name, ref_.kind, ref_.commit.sha] }
      assert_equal 2, git.commit_count(second)

      commit = git.last_commit(second)
      assert_equal ["Second", "Ada", "ada@example.com", second.first(7)], [commit.subject, commit.author_name, commit.author_email, commit.short_sha]
      assert_equal "Initial commit", git.last_commit(second, "app").subject
    end
  end

  test "lists and resolves annotated and lightweight tags, measures divergence and checks branch names" do
    Dir.mktmpdir do |dir_|
      git = Repository::Git.new(Pathname(dir_).join("x.git"))
      git.init_bare(default_branch: "main")
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      tree = git.mktree([])
      base = git.commit_tree(tree, message: "Base", author: person, committer: person)
      main = git.commit_tree(tree, message: "On main", author: person, committer: person, parents: [base])
      feature = git.commit_tree(tree, message: "On feature", author: person, committer: person, parents: [base])
      feature = git.commit_tree(tree, message: "More feature", author: person, committer: person, parents: [feature])
      git.create_ref("refs/heads/main", main)
      git.create_ref("refs/heads/feature", feature)
      git.create_ref("refs/tags/v0.1.0", base)
      system("git", "--git-dir=#{git.path}", "-c", "user.name=Ada", "-c", "user.email=ada@example.com", "tag", "-a", "v0.2.0", "-m", "Release", main, exception: true)

      tags = git.refs.select { |ref_| ref_.kind == :tag }
      assert_equal [["v0.1.0", base, "Base"], ["v0.2.0", main, "On main"]], tags.map { |ref_| [ref_.name, ref_.commit.sha, ref_.commit.subject] }
      assert_equal main, git.resolve("v0.2.0")
      assert_equal [2, 1], git.ahead_behind(main, feature)
      assert git.branch?("feature")
      assert_not git.branch?("v0.1.0")
      assert git.valid_branch_name?("feat/menu-2")
      ["", "HEAD", "-x", "a..b", "a b", "a/", "x.lock", "a:b"].each { |name_| assert_not git.valid_branch_name?(name_), name_ }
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

  test "counts and pages the commits of a path and tells trees from blobs" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/a.rb" => "a\n", "README.md" => "hi\n" })
      push_commit(repository, files: { "app/a.rb" => "b\n" }, message: "Change a")
      push_commit(repository, files: { "README.md" => "bye\n" }, message: "Change readme")
      git = repository.git
      head = repository.head_sha

      assert_equal 3, git.commit_count(head)
      assert_equal 2, git.commit_count(head, "app")
      assert_equal ["Change a"], git.log(head, limit: 1, skip: 0, file_path: "app/a.rb").map(&:subject)
      assert_equal ["Initial commit"], git.log(head, limit: 5, skip: 1, file_path: "app").map(&:subject)
      assert_equal "tree", git.object_type(head, "app")
      assert_equal "blob", git.object_type(head, "app/a.rb")
      assert_nil git.object_type(head, "nope")
    end
  end

  test "splits a conventional commit subject and preserves a leading gitmoji" do
    commit = ->(subject_) { Repository::Git::Commit.new("a" * 40, "Ada", "ada@example.com", Time.current, subject_) }

    assert_equal ["✨", "feat(repositories):", "show a breadcrumb"], commit.("✨ feat(repositories): show a breadcrumb").subject_parts
    assert_equal ["💄", "style(theme):", "switch palette"], commit.("💄 style(theme): switch palette").subject_parts
    assert_equal [":bug:", "fix!:", "break things"], commit.(":bug: fix!: break things").subject_parts
    assert_equal [nil, nil, "Initial commit"], commit.("Initial commit").subject_parts
  end
end
