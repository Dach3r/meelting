require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "shows a public profile to visitors with only public repositories" do
    get user_path("alan")

    assert_response :success
    assert_select "h1", "Alan Turing"
    assert_select "##{dom_id(repositories(:public_notes))}"
    assert_select "##{dom_id(repositories(:secret_notes))}", count: 0
    assert_select "a[href=?]", edit_profile_path, count: 0
    assert_select "nav[aria-label='Secciones del perfil'] a[aria-current=page]", text: "Resumen"
    assert_select "#contributions"
    assert_select "main.rounded-\\[28px\\].bg-surface"
    assert_select "[data-controller=sidebar]"
    assert_select "nav[aria-label='#{I18n.t("sidebar.label")}'] a[href=?]", runs_path, count: 0
    assert_select "header button[aria-label=?]", I18n.t("navbar.search_label")
    assert_select "header a[href=?]", new_session_path
  end

  test "shows all repositories and the edit link to the owner" do
    sign_in_as users(:two)
    get user_path("alan")

    assert_select "##{dom_id(repositories(:secret_notes))}"
    assert_select "a[href=?]", edit_profile_path
    assert_select "a[href=?]", repository_path("alan", "notes")
  end

  test "does not link repositories for visitors" do
    sign_in_as users(:one)
    get user_path("alan")

    assert_select "a[href=?]", repository_path("alan", "notes"), count: 0
  end

  test "says when a user has no public repositories" do
    get user_path("ada")

    assert_select "#no_repositories", "ada no tiene repositorios públicos."
  end

  test "shows bio and location" do
    users(:two).update!(bio: "Breaks codes", location: "Bletchley")
    get user_path("alan")

    assert_select "#profile_bio", "Breaks codes"
    assert_select "#profile_location", "Bletchley"
  end

  test "an unknown user is not found" do
    get user_path("nobody")
    assert_response :not_found
  end
end
