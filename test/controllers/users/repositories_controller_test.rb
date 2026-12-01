require "test_helper"

class Users::RepositoriesControllerTest < ActionDispatch::IntegrationTest
  test "lists the owner's repositories and offers a new one" do
    sign_in_as users(:one)
    get user_repositories_path("ada")

    assert_response :success
    assert_select "input[type=search][name=q]"
    assert_select "##{dom_id(repositories(:meelting))}"
    assert_select "##{dom_id(repositories(:public_notes))}", count: 0
    assert_select "main a[href=?]", new_repository_path
    assert_select "nav[aria-label='Secciones del perfil'] a[aria-current=page]", text: /Repositorios/
  end

  test "lists only public repositories of another user" do
    sign_in_as users(:one)
    get user_repositories_path("alan")

    assert_response :success
    assert_select "##{dom_id(repositories(:public_notes))}"
    assert_select "##{dom_id(repositories(:secret_notes))}", count: 0
    assert_select "main a[href=?]", new_repository_path, count: 0
  end

  test "offers to create a first repository when the owner's list is empty" do
    repositories(:meelting).update!(archived_at: Time.current)
    sign_in_as users(:one)
    get user_repositories_path("ada")

    assert_response :success
    assert_select "#no_repositories h2", "Aún no tienes repositorios"
    assert_select "#no_repositories a[href=?]", new_repository_path, text: "Crear repositorio"
    assert_select "main a[href=?]", new_repository_path, count: 1
    assert_select "input[type=search][name=q]", count: 0
  end

  test "is public" do
    get user_repositories_path("alan")

    assert_response :success
    assert_select "##{dom_id(repositories(:public_notes))}"
  end

  test "filters by name" do
    sign_in_as users(:two)
    get user_repositories_path("alan", q: "secret")

    assert_select "##{dom_id(repositories(:secret_notes))}"
    assert_select "##{dom_id(repositories(:public_notes))}", count: 0
  end

  test "says when nothing matches" do
    get user_repositories_path("alan", q: "zzz")

    assert_select "#no_repositories", "No repository matches “zzz”."
  end

  test "updates the results frame when searching and clearing the query" do
    headers = { "Turbo-Frame" => "repository_results" }

    get user_repositories_path("alan"), params: { q: "secret" }, headers: headers

    assert_response :success
    assert_select "turbo-frame#repository_results[target='_top']" do
      assert_select "#no_repositories", "No repository matches “secret”."
      assert_select "##{dom_id(repositories(:secret_notes))}", count: 0
    end

    get user_repositories_path("alan"), params: { q: "" }, headers: headers

    assert_response :success
    assert_select "turbo-frame#repository_results" do
      assert_select "##{dom_id(repositories(:public_notes))}"
      assert_select "#no_repositories", count: 0
    end
  end

  test "hides archived repositories" do
    repositories(:public_notes).update!(archived_at: Time.current)
    get user_repositories_path("alan")

    assert_select "##{dom_id(repositories(:public_notes))}", count: 0
    assert_select "turbo-frame#repository_results section#no_repositories" do
      assert_select "h2", "alan has no public repositories."
      assert_select "a", count: 0
    end
    assert_select "input[type=search][name=q]", count: 0
  end
end
