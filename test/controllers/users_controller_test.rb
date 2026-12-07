require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "shows a public profile to visitors with only public repositories" do
    get user_path("alan")

    assert_response :success
    assert_select "h1", "Alan Turing"
    assert_select "##{dom_id(repositories(:public_notes))}"
    assert_select "##{dom_id(repositories(:secret_notes))}", count: 0
    assert_select "a[href=?]", settings_path(anchor: "profile"), count: 0
    assert_select "nav[aria-label='Profile sections'] a[aria-current=page]", text: "Overview"
    assert_select "#contributions"
    assert_select "main.rounded-\\[28px\\].bg-surface"
    assert_select "[data-controller=sidebar]"
    assert_select "nav[aria-label='#{I18n.t("sidebar.label")}'] a[href=?]", runs_path, count: 0
    assert_select "header button[aria-label=?]", I18n.t("navbar.search_label")
    assert_select "header a[href=?]", new_session_path
  end

  test "shows the activity of the selected day" do
    get user_path("alan", date: "2026-11-27")

    assert_response :success
    assert_select "#contribution_activity h3", "November 27, 2026"
  end

  test "renders the contributions and the selected day inside a turbo frame" do
    get user_path("alan", date: "2026-11-27")

    assert_select "turbo-frame#contributions_frame #contribution_activity"
    assert_select "turbo-frame#contributions_frame a[data-turbo-frame=contributions_frame][data-turbo-action=advance]"
  end

  test "ignores an invalid date" do
    get user_path("alan", date: "not-a-date")

    assert_response :success
    assert_select "#contribution_activity", count: 0
  end

  test "shows all repositories and the edit link to the owner" do
    sign_in_as users(:two)
    get user_path("alan")

    assert_select "##{dom_id(repositories(:secret_notes))}"
    assert_select "a[href=?]", settings_path(anchor: "profile")
    assert_select "a[href=?]", repository_path("alan", "notes")
  end

  test "links public repositories for visitors" do
    get user_path("alan")

    assert_select "a[href=?]", repository_path("alan", "notes")
  end

  test "says when a user has no public repositories" do
    get user_path("ada")

    assert_select "#no_repositories h2", "ada has no public repositories."
    assert_select "#no_repositories a[href=?]", user_repositories_path("ada"), text: "View all"
  end

  test "shows bio and country" do
    users(:two).update!(bio: "Breaks codes", country: countries(:colombia))
    get user_path("alan")

    assert_select "#profile_bio", "Breaks codes"
    assert_select "#profile_country", "Colombia"
  end

  test "an unknown user is not found" do
    get user_path("nobody")
    assert_response :not_found
  end
end
