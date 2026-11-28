require "test_helper"

class Users::RepositoriesControllerTest < ActionDispatch::IntegrationTest
  test "lists the owner's repositories and offers a new one" do
    sign_in_as users(:one)
    get user_repositories_path("ada")

    assert_response :success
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

    assert_select "#no_repositories", "Ningún repositorio coincide con «zzz»."
  end

  test "hides archived repositories" do
    repositories(:public_notes).update!(archived_at: Time.current)
    get user_repositories_path("alan")

    assert_select "##{dom_id(repositories(:public_notes))}", count: 0
  end
end
