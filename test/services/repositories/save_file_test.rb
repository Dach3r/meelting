require "test_helper"

class Repositories::SaveFileTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @repository = repositories(:meelting)
  end

  def save_file(**options)
    defaults = { user: @user, branch: "main", base_commit: @repository.head_sha }
    Repositories::SaveFile.call(@repository, **defaults.merge(options))
  end

  def commit_header(commit, format)
    Open3.capture2("git", "--git-dir=#{@repository.git_path}", "log", "-1", "--format=#{format}", commit).first.strip
  end

  def git_files(commit)
    @repository.git.paths(commit)
  end

  test "edits a file and moves the branch to a commit on top of the old head" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n", "lib/tool.rb" => "old\n" })
      base = @repository.head_sha

      result = save_file(path: "lib/tool.rb", original_path: "lib/tool.rb", content: "new\n")

      assert_equal :saved, result.status
      assert_equal "main", result.branch
      assert_equal result.commit, @repository.git.resolve("main")
      assert_equal "new\n", @repository.git.blob_at("main", "lib/tool.rb")
      assert_equal [base], @repository.git.commit_parents(result.commit)
      assert_equal "Update lib/tool.rb", @repository.git.log(result.commit, limit: 1).first.subject
    end
  end

  test "records the user as author and the configured identity as committer" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      result = save_file(path: "README.md", original_path: "README.md", content: "Hi\n", summary: "Say hi", description: "Longer text")

      author_name, author_email, committer_name, committer_email, body = commit_header(result.commit, "%an|%ae|%cn|%ce|%B").split("|", 5)
      assert_equal @user.full_name, author_name
      assert_equal @user.email_address, author_email
      assert_equal Rails.configuration.x.git_committer[:name], committer_name
      assert_equal Rails.configuration.x.git_committer[:email], committer_email
      assert_equal "Say hi\n\nLonger text", body.strip
    end
  end

  test "stores line breaks as LF even when the browser submits CRLF" do
    with_git_root do
      create_bare_repository(@repository, files: { "notes.txt" => "a\n" })

      result = save_file(path: "notes.txt", original_path: "notes.txt", content: "one\r\ntwo\rthree\n")

      assert_equal :saved, result.status
      assert_equal "one\ntwo\nthree\n", @repository.git.blob_at("main", "notes.txt")
    end
  end

  test "creates a new file inside folders that do not exist yet" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      result = save_file(path: "docs/guides/setup.md", content: "Setup\n")

      assert_equal :saved, result.status
      assert_equal "Setup\n", @repository.git.blob_at("main", "docs/guides/setup.md")
      assert_equal "Create docs/guides/setup.md", @repository.git.log(result.commit, limit: 1).first.subject
    end
  end

  test "renames a file in the same commit" do
    with_git_root do
      create_bare_repository(@repository, files: { "old.txt" => "same\n", "README.md" => "# Meelting\n" })

      result = save_file(path: "moved/new.txt", original_path: "old.txt", content: "same\n")

      assert_equal :saved, result.status
      assert_includes git_files(result.commit), "moved/new.txt"
      assert_not_includes git_files(result.commit), "old.txt"
      assert_equal "Rename old.txt to moved/new.txt", @repository.git.log(result.commit, limit: 1).first.subject
    end
  end

  test "commits to a new branch and leaves the default branch where it was" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })
      base = @repository.head_sha

      result = save_file(path: "README.md", original_path: "README.md", content: "Changed\n", new_branch: "edit-abc")

      assert_equal :saved, result.status
      assert_equal "edit-abc", result.branch
      assert_equal result.commit, @repository.git.resolve("edit-abc")
      assert_equal base, @repository.git.resolve("main")
      assert_equal [base], @repository.git.commit_parents(result.commit)
    end
  end

  test "reports no changes when the content is the same" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })
      base = @repository.head_sha

      assert_equal :no_changes, save_file(path: "README.md", original_path: "README.md", content: "# Meelting\n").status
      assert_equal base, @repository.git.resolve("main")
    end
  end

  test "reports a conflict and writes nothing when the file changed since it was loaded" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })
      loaded = @repository.head_sha
      save_file(path: "README.md", original_path: "README.md", content: "Someone else\n", base_commit: loaded)
      head = @repository.git.resolve("main")

      result = save_file(path: "README.md", original_path: "README.md", content: "Mine\n", base_commit: loaded)

      assert_equal :conflict, result.status
      assert_equal head, @repository.git.resolve("main")
      assert_equal "Someone else\n", @repository.git.blob_at("main", "README.md")
    end
  end

  test "applies an edit when other files changed since it was loaded" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n", "other.txt" => "x\n" })
      loaded = @repository.head_sha
      save_file(path: "other.txt", original_path: "other.txt", content: "y\n", base_commit: loaded)

      result = save_file(path: "README.md", original_path: "README.md", content: "Mine\n", base_commit: loaded)

      assert_equal :saved, result.status
      assert_equal "y\n", @repository.git.blob_at("main", "other.txt")
      assert_equal "Mine\n", @repository.git.blob_at("main", "README.md")
    end
  end

  test "refuses a path that already exists" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      assert_equal :path_taken, save_file(path: "README.md", content: "x\n").status
    end
  end

  test "refuses invalid paths" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      ["", "/abs.txt", "dir/", "a//b", "../x", "a/./b", ".git/config", "README.md/child"].each do |path|
        assert_equal :invalid_path, save_file(path: path, content: "x\n").status, "expected #{path.inspect} to be refused"
      end
    end
  end

  test "refuses a new branch name that exists or is invalid" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      assert_equal :branch_taken, save_file(path: "a.txt", content: "x\n", new_branch: "main").status
      assert_equal :invalid_branch, save_file(path: "a.txt", content: "x\n", new_branch: "bad..name").status
    end
  end

  test "reports a missing branch" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })

      assert_equal :unknown_branch, save_file(path: "a.txt", content: "x\n", branch: "gone").status
    end
  end

  test "uses the given summary and falls back to a default when it is blank" do
    assert_equal "Create a.txt", Repositories::SaveFile.default_summary(path: "a.txt")
    assert_equal "Update a.txt", Repositories::SaveFile.default_summary(path: "a.txt", original_path: "a.txt")
    assert_equal "Rename a.txt to b.txt", Repositories::SaveFile.default_summary(path: "b.txt", original_path: "a.txt")
  end
end
