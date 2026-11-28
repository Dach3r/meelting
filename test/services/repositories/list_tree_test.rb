require "test_helper"

class Repositories::ListTreeTest < ActiveSupport::TestCase
  test "lists folders first with the last commit of each entry and the readme" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n", "app/models/user.rb" => "class User; end\n", ".env.example" => "A=1\n" })

      tree = Repositories::ListTree.call(repository, ref: "main")

      assert tree.root?
      assert_equal %w[app .env.example README.md], tree.entries.map(&:name)
      assert_equal %i[tree blob blob], tree.entries.map(&:kind)
      assert_equal "Initial commit", tree.entries.first.commit.subject
      assert_equal "Initial commit", tree.last_commit.subject
      assert_equal 1, tree.commit_count
      assert_equal "README.md", tree.readme.name
      assert_equal "# Meelting\n", tree.readme.text
      assert_includes tree.readme.html, %(<h1 id="user-content-meelting">Meelting)
      assert_equal "Test", tree.authors["test@example.com"]
    end
  end

  test "lists a subfolder with paths relative to the root" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/models/user.rb" => "class User; end\n" })

      tree = Repositories::ListTree.call(repository, ref: "main", path: "app/")

      assert_equal "app", tree.path
      assert_equal ["app/models"], tree.entries.map(&:path)
      assert_nil tree.readme
    end
  end

  test "maps commit authors to meelting usernames by email" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "hi\n" })
      users(:one).update_column(:email_address, "test@example.com")

      tree = Repositories::ListTree.call(repository, ref: "main")

      assert_equal "ada", tree.authors["test@example.com"]
    end
  end

  test "returns nil for an unknown branch, a missing folder or a file" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "hi\n" })

      assert_nil Repositories::ListTree.call(repository, ref: "missing")
      assert_nil Repositories::ListTree.call(repository, ref: "main", path: "nope")
      assert_nil Repositories::ListTree.call(repository, ref: "main", path: "README.md")
    end
  end
end
