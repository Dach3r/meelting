require "test_helper"

class Repositories::TreesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "shows a subfolder with a breadcrumb and a parent link" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app/models/user.rb" => "class User; end\n", "app/README.md" => "App notes\n" })

      get repository_tree_path("ada", "meelting", "app")

      assert_response :success
      assert_select "#tree_breadcrumb a[href=?]", repository_path("ada", "meelting"), "meelting"
      assert_select "#tree_breadcrumb [aria-current=page]", "app"
      assert_select "#file_table a[aria-label=?][href=?]", "Carpeta superior", repository_path("ada", "meelting")
      assert_equal %w[app/models app/README.md], css_select("#file_table [data-entry]").map { |row_| row_["data-entry"] }
      assert_select "#readme", /App notes/
      assert_select "#copy_path [data-clipboard-target=source]", "app"
      assert_select "#history_link[href=?]", repository_commits_path("ada", "meelting", "app")
      assert_select "#last_commit a[href=?]", repository_commits_path("ada", "meelting", "app"), /1 confirmación/
      assert_select "#file_tree [data-node=app] a[aria-current=page]"
      assert_equal %w[app app/models app/README.md], css_select("#file_tree [data-node]").map { |node_| node_["data-node"] }
    end
  end

  test "returns not found for a file path or a missing folder" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      get repository_tree_path("ada", "meelting", "README.md")
      assert_response :not_found

      get repository_tree_path("ada", "meelting", "nope")
      assert_response :not_found
    end
  end

  test "scopes repositories to the current user" do
    get repository_tree_path("alan", "notes", "app")

    assert_response :not_found
  end

  test "offers adding a file in the current folder to the owner" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app/models/user.rb" => "class User; end\n" })

      get repository_tree_path("ada", "meelting", "app")

      assert_select "#new_file[href=?]", repository_new_file_path("ada", "meelting", "app", ref: "main")
    end
  end
end
