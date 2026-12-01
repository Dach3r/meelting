require "test_helper"

class Repositories::BranchesControllerTest < ActionDispatch::IntegrationTest
  test "the counter opens the public branch list" do
    with_git_root do
      repository = repositories(:public_notes)
      create_bare_repository(repository, files: { "README.md" => "# Notes\n" })

      get repository_path("alan", "notes")

      assert_select 'a[href="/alan/repositories/notes/branches/"]', text: "1 branch"

      get "/alan/repositories/notes/branches/"

      assert_response :success
      assert_select 'button[data-name="main"]', text: /main/
      assert_select 'article[data-name="main"] h2', text: "main"
      assert_select 'article[data-name="main"] a[href="/alan/repositories/notes/branches/main"]', text: /View code/
    end
  end

  test "the owner sees each branch with its status and a compare link" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)
      post repository_branches_path("ada", "meelting"), params: { branch: { name: "feat/menu", from: "main" } }

      get repository_branches_path("ada", "meelting")

      assert_select 'article[data-name="main"]', text: /Predeterminada/
      assert_select 'article[data-name="feat/menu"]', text: /Activa/
      assert_select 'article[data-name="feat/menu"] a[href*="pull_requests/new"]', text: /Comparar con main/
      assert_select 'article[data-name="main"] a[href*="pull_requests/new"]', count: 0
    end
  end

  test "the branch list respects private repository visibility" do
    get repository_branches_path("ada", "meelting")

    assert_response :not_found
  end

  test "requires authentication" do
    post repository_branches_path("ada", "meelting"), params: { branch: { name: "feature", from: "main" } }

    assert_redirected_to new_session_path
  end

  test "creates a branch from the current ref and opens it" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)

      post repository_branches_path("ada", "meelting"), params: { branch: { name: "feat/menu.v2", from: "main" } }

      assert_redirected_to "/ada/repositories/meelting/branches/feat%2Fmenu.v2"
      assert_equal repository.head_sha, repository.git.resolve("feat/menu.v2")

      follow_redirect!

      assert_response :success
      assert_select "#branch_menu summary", %r{feat/menu\.v2}
    end
  end

  test "explains why a branch can't be created" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)

      post repository_branches_path("ada", "meelting"), params: { branch: { name: "main", from: "main" } }, as: :turbo_stream

      assert_response :unprocessable_entity
      assert_select "turbo-stream[action=update][target=branch_menu_error] template", "Ya existe una rama llamada «main»."
    end
  end

  test "is limited to the owner" do
    with_git_root do
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "# Notes\n" })
      sign_in_as users(:one)

      post repository_branches_path("alan", "notes"), params: { branch: { name: "feature", from: "main" } }

      assert_response :not_found
      assert_nil repositories(:public_notes).git.resolve("feature")
    end
  end
end
