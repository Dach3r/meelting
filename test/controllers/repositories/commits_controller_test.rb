require "test_helper"

class Repositories::CommitsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "lists the commits of a folder grouped by day with the tree opened on it" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/a.rb" => "0\n", "README.md" => "hi\n" })
      push_commit(repository, files: { "app/a.rb" => "1\n" }, message: "✨ feat(app): change a")

      get repository_commits_path("ada", "meelting", "app")

      assert_response :success
      assert_select "#commits_header h1", "Historial"
      assert_select "#commits_header .nb-chip", "2 commits"
      assert_select "#commits_breadcrumb [aria-current=page]", "app"
      assert_select "[data-commit]", 2
      assert_select "[data-commit]:first-child", /feat\(app\):\s+change a/
      assert_select "[data-commit]", { text: /✨/, count: 0 }
      assert_select "#file_tree [data-node=app] a[aria-current=page]"
      assert_select "#commits_pagination", 0
    end
  end

  test "lists the whole branch at the root and not found for a missing path" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "hi\n" })

      get repository_commits_path("ada", "meelting")
      assert_response :success
      assert_select "[data-commit]", 1

      get repository_commits_path("ada", "meelting", "nope")
      assert_response :not_found
    end
  end

  test "scopes repositories to the current user" do
    get repository_commits_path("alan", "secret-notes")

    assert_response :not_found
  end
end
