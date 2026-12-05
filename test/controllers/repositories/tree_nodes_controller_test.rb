require "test_helper"

class Repositories::TreeNodesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "renders the rows of a folder without the layout" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app/models/user.rb" => "x", "app/README.md" => "x" })

      get repository_tree_nodes_path("ada", "meelting", dir: "app")

      assert_response :success
      assert_select "[data-node='app/models'][data-depth='1'] button"
      assert_select "[data-node='app/README.md'] a"
      assert_no_match(/<html/, response.body)
    end
  end

  test "links files to their editors when asked to" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app/README.md" => "x" })

      get repository_tree_nodes_path("ada", "meelting", dir: "app", edit_files: true)

      assert_select "[data-node='app/README.md'] a[href=?]", "/ada/repositories/meelting/edit/app/README.md?ref=main"
    end
  end

  test "returns not found for an unknown folder" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "x" })

      get repository_tree_nodes_path("ada", "meelting", dir: "nope")

      assert_response :not_found
    end
  end

  test "hides private repositories without a session" do
    sign_out
    get repository_tree_nodes_path("ada", "meelting", dir: "app")

    assert_response :not_found
  end
end
