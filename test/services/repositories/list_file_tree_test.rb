require "test_helper"

class Repositories::ListFileTreeTest < ActiveSupport::TestCase
  test "opens the folders on the way to the current path and marks it current" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/models/user.rb" => "x", "app/views/a.erb" => "x", "lib/x.rb" => "x", "README.md" => "x" })

      nodes = Repositories::ListFileTree.call(repository, ref: "main", path: "app/models/user.rb")

      assert_equal %w[app app/models app/models/user.rb app/views lib README.md], nodes.map(&:path)
      assert_equal [0, 1, 2, 1, 0, 0], nodes.map(&:depth)
      assert_equal %w[app app/models], nodes.select(&:open).map(&:path)
      assert_equal ["app/models/user.rb"], nodes.select(&:current).map(&:path)
    end
  end

  test "lists only the top level at the root and nothing for a missing ref" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/models/user.rb" => "x", "README.md" => "x" })

      assert_equal %w[app README.md], Repositories::ListFileTree.call(repository, ref: "main").map(&:path)
      assert_empty Repositories::ListFileTree.call(repository, ref: "nope")
    end
  end

  test "lists only the direct children of a folder, closed" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/models/user.rb" => "x", "app/models/a/b.rb" => "x", "app/views/a.erb" => "x" })

      nodes = Repositories::ListFileTree.call(repository, ref: "main", dir: "app")

      assert_equal %w[app/models app/views], nodes.map(&:path)
      assert_equal [1, 1], nodes.map(&:depth)
      assert_empty nodes.select(&:open)
    end
  end
end
