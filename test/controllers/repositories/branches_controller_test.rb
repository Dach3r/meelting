require "test_helper"

class Repositories::BranchesControllerTest < ActionDispatch::IntegrationTest
  test "the counter opens the public branch list" do
    with_git_root do
      repository = repositories(:public_notes)
      create_bare_repository(repository, files: { "README.md" => "# Notes\n" })

      get repository_path("alan", "notes")

      assert_select 'a[href="/alan/repositories/notes/branches"]', text: "1 branch"

      get "/alan/repositories/notes/branches"

      assert_response :success
      assert_select 'button[data-name="main"]', text: /main/
      assert_select 'article[data-name="main"] h2', text: "main"
      assert_select 'article[data-name="main"] a[href="/alan/repositories/notes/branches/main"]', text: /View code/
    end
  end

  test "branch details offer a searchable comparison menu for other branches" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)
      repository.git.create_ref("refs/heads/feat/menu", repository.head_sha)
      repository.git.create_ref("refs/heads/docs", repository.head_sha)

      get repository_branches_path("ada", "meelting")

      assert_select 'article[data-name="main"]', text: /Predeterminada/
      assert_select 'article[data-name="feat/menu"]', text: /Activa/
      comparison_path = nil
      assert_select 'article[data-name="feat/menu"]' do
        assert_select 'summary[aria-haspopup="dialog"]', "Comparar"
        assert_select '[role="dialog"] input[role="combobox"]'
        assert_select '[role="option"][data-name="feat/menu"]', count: 0
        assert_select '[role="option"][data-name="main"]'
        assert_select '[role="option"][data-name="docs"]' do |options|
          comparison_path = options.first["href"]
        end
      end

      get comparison_path
      assert_response :success
      assert_select 'select[name="source_branch"] option[selected]', "feat/menu"
      assert_select 'select[name="target_branch"] option[selected]', "docs"
      assert_select "a[href=?]", repository_branches_path("ada", "meelting"), "Volver"
    end
  end

  test "compares public branches at a shareable URL without creating a pull request" do
    with_git_root do
      repository = repositories(:public_notes)
      create_bare_repository(repository, files: { "README.md" => "# Notes\n" })
      repository.git.create_ref("refs/heads/feat/menu+docs", repository.head_sha)
      push_commit(repository, branch: "feat/menu+docs", files: { "menu.txt" => "Menu\n" }, message: "Add menu")
      path = compare_repository_branches_path("alan", "notes")
      comparison_path = "#{path}?feat%2Fmenu%2Bdocs...main"

      assert_no_difference "PullRequest.count" do
        get path, params: { source_branch: "feat/menu+docs", target_branch: "main" }
        assert_redirected_to comparison_path
        follow_redirect!
      end

      assert_response :success
      assert_select 'form[method="get"] select[name="source_branch"] option[selected]', "feat/menu+docs"
      assert_select 'form[method="get"] select[name="target_branch"] option[selected]', "main"
      assert_select 'form[data-action="change->auto-submit#submit"][data-turbo-action=advance] select option[value=""]', count: 0
      assert_select "#changes summary", "menu.txt"
      assert_select "#changes [data-diff-line=addition] code", "+Menu"
      assert_select 'form[method="post"][action*="pull_requests"]', count: 0

      get "#{path}?main...feat/menu+docs"
      assert_response :success
      assert_select "#changes p", "The source branch has no file changes to show."

      back_url = repository_branches_path("alan", "notes", ref: "main")
      back_query = { back_url: back_url }.to_query
      get "#{path}?#{back_query}"
      assert_response :success
      assert_select "a[href=?]", back_url, "Back"
      assert_select "input[name=back_url][value=?]", back_url
      assert_select 'select[required] option[value=""][disabled][selected]', count: 2
      assert_select "#changes", count: 0

      get path, params: { source_branch: "feat/menu+docs", target_branch: "main", back_url: back_url }
      assert_redirected_to "#{comparison_path}&#{back_query}"
      follow_redirect!
      assert_select "a[href=?]", back_url, "Back"
      assert_select "#changes summary", "menu.txt"

      get "#{comparison_path}&#{{ back_url: "//example.com" }.to_query}"
      assert_select "a[href=?]", repository_branches_path("alan", "notes"), "Back"
      assert_select "input[name=back_url]", count: 0

      get "#{path}?missing...main"
      assert_response :success
      assert_select '[role="status"]', "Select two branches that exist in this repository."
    end
  end

  test "branch comparison respects private repository visibility" do
    get "#{compare_repository_branches_path("ada", "meelting")}?feature...main"

    assert_response :not_found
  end

  test "shows all pull requests created from a branch with their status" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)
      repository.git.create_ref("refs/heads/feat/menu", repository.head_sha)
      push_commit(repository, branch: "feat/menu", files: { "menu.txt" => "Menu\n" }, message: "Add menu")
      attributes = { user: users(:one), source_branch: "feat/menu", target_branch: "main" }
      closed = repository.pull_requests.create!(**attributes, title: "Old menu", closed_at: Time.current)
      open = repository.pull_requests.create!(**attributes, title: "New menu")

      get repository_branches_path("ada", "meelting")

      assert_response :success
      assert_select 'button[data-name="feat/menu"]', text: /2 PRs/
      assert_select 'button[data-name="main"]', text: /PR/, count: 0
      assert_select 'article[data-name="feat/menu"]' do
        assert_select "a[href=?]", repository_pull_request_path("ada", "meelting", closed), text: /#1.*Old menu.*Cerrado/m
        assert_select "a[href=?]", repository_pull_request_path("ada", "meelting", open), text: /#2.*New menu.*Abierto/m
      end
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

  test "keeps the code accessible for a branch named compare" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)

      post repository_branches_path("ada", "meelting"), params: { branch: { name: "compare", from: "main" } }

      assert_redirected_to repository_path("ada", "meelting", ref: "compare")
      follow_redirect!
      assert_response :success
      assert_select "#branch_menu summary", /compare/

      get compare_repository_branches_path("ada", "meelting")
      assert_response :success
      assert_select "h1", "Comparar ramas"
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
