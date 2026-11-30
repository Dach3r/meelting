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
      readme = tree.documents.sole
      assert_equal :readme, readme.kind
      assert_equal "README.md", readme.name
      assert_equal "# Meelting\n", readme.text
      assert_includes readme.html, %(<h1 id="user-content-meelting">Meelting)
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
      assert_empty tree.documents
    end
  end

  test "previews contribution and license files from the selected directory without a readme" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: {
        "docs/contributing.MD" => "# How to help\n",
        "docs/LICENSE" => Rails.root.join("LICENSE").read,
        "docs/README.md/example.txt" => "A directory with a document name"
      })

      tree = Repositories::ListTree.call(repository, ref: "main", path: "docs")

      assert_equal %i[contributing license], tree.documents.map(&:kind)
      contributing, license = tree.documents
      assert_includes contributing.html, "How to help"
      assert_equal "AGPL-3.0", license.spdx_id
      assert_nil license.html
    end
  end

  test "omits documents whose symlinks cannot resolve to a file within the commit" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, symlinks: {
        "CLAUDE.md" => "../AGENT.md",
        "AGENT.md" => "missing.md",
        "README.md" => "README.md"
      })

      tree = Repositories::ListTree.call(repository, ref: "main")

      assert_empty tree.documents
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
