require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "requires authentication" do
    get settings_path
    assert_redirected_to new_session_path
  end

  test "settings shows the current user's fields" do
    sign_in_as @user
    get settings_path

    assert_response :success
    assert_select "#user_first_name[value=?]", "Ada"
    assert_select "#user_job_title[autocomplete='organization-title']"
    public_help = I18n.t("settings.profile.visibility_help.public", locale: :es)
    private_help = I18n.t("settings.profile.visibility_help.private", locale: :es)
    assert_select "select#user_profile_visibility option[selected][value='public'][data-description=?]", public_help
    assert_select "select#user_profile_visibility option[value='private'][data-description=?]", private_help
    assert_select "#profile_visibility_help span", public_help
    assert_select "#profile_visibility_help svg[aria-hidden=true]"
    assert_select "textarea#user_bio[maxlength='160']"
    assert_select "select#user_country_id option[value=?]", countries(:colombia).id, text: "Colombia"
  end

  test "settings nav links every section and marks the current one" do
    sign_in_as @user
    get settings_path

    assert_select "nav[aria-label] a[aria-current=page][href=?]", settings_path
    assert_select "nav a[href=?]", access_tokens_path
    assert_select "nav a[href=?]", provider_credentials_path
    assert_select "nav a[href=?]", settings_section_path("preferences")
  end

  test "preferences renders its pane" do
    sign_in_as @user

    get settings_section_path("preferences")

    assert_response :success
    assert_select "#theme"
    assert_select "#locale"
    assert_select "select#user_time_zone option[value=?]", "America/Bogota"
    assert_select "nav a[aria-current=page][href=?]", settings_section_path("preferences")
    assert_select "#user_first_name", count: 0
  end

  test "preferences saves, displays and clears the account time zone" do
    sign_in_as @user
    preferences_path = settings_section_path("preferences")
    update_path = settings_path(section: "preferences")

    patch update_path, params: { user: { time_zone: "America/Bogota", first_name: "Changed" } }

    assert_redirected_to settings_section_path("preferences", anchor: "time_zone")
    assert_equal "America/Bogota", @user.reload.time_zone
    assert_equal "Ada", @user.first_name

    get preferences_path
    assert_select "select#user_time_zone option[selected][value=?]", "America/Bogota"

    patch update_path, params: { user: { time_zone: "" } }

    assert_redirected_to settings_section_path("preferences", anchor: "time_zone")
    assert_nil @user.reload.time_zone
  end

  test "preferences rejects an invalid time zone" do
    sign_in_as @user

    patch settings_path(section: "preferences"), params: { user: { time_zone: "Invalid/Zone" } }

    assert_response :unprocessable_entity
    assert_select "#time_zone [role=alert]"
    assert_nil @user.reload.time_zone
  end

  test "settings header shows the active navigation label" do
    sign_in_as @user

    [settings_path, access_tokens_path, new_access_token_path, provider_credentials_path, settings_section_path("preferences")].each do |path|
      get path

      assert_response :success
      active_link = css_select("main nav a[aria-current=page]").sole
      assert_select "main h1", text: active_link.text.strip, count: 1
      assert_select "main h1", count: 1
      assert_select "main > header p", count: 0
      assert_equal active_link.at_css("svg").inner_html, css_select("main > header span[aria-hidden] > svg").sole.inner_html
    end
  end

  test "unknown section is not routable" do
    sign_in_as @user

    get "/settings/unknown"

    assert_response :not_found
  end

  test "the former model keys path is not routable" do
    sign_in_as @user

    get "/settings/model_keys"

    assert_response :not_found
  end

  test "update saves the profile and returns to settings" do
    sign_in_as @user
    patch settings_path, params: { user: { first_name: "Augusta", job_title: "  Mathematician ", bio: "  Poetical science ", country_id: countries(:colombia).id, username: "hacked" } }

    assert_redirected_to settings_path(anchor: "profile")
    @user.reload
    assert_equal "Augusta", @user.first_name
    assert_equal "Mathematician", @user.job_title
    assert_equal "Poetical science", @user.bio
    assert_equal countries(:colombia), @user.country
    assert_equal "ada", @user.username

    follow_redirect!
    assert_select "dialog#profile_updated[data-controller='status-dialog'][data-turbo-temporary] h2",
      I18n.t("settings.update.updated", locale: :es)
    assert_select "dialog#profile_updated [data-status-dialog-target='progress']"
    assert_select "dialog#profile_updated button", count: 0
    assert_select "#flash_toasts", count: 0

    get settings_path
    assert_select "dialog#profile_updated", count: 0
  end

  test "update with invalid data re-renders the form" do
    sign_in_as @user
    patch settings_path, params: { user: { first_name: "", bio: "x" * 161 } }

    assert_response :unprocessable_entity
    assert_select "#error_explanation li", 2
    assert_select "dialog#profile_updated", count: 0
  end

  test "private profiles keep public repositories visible and hide personal details and activity" do
    profile = users(:two)
    overview_path = user_path(profile.username)
    repositories_path = user_repositories_path(profile.username)
    stars_path = user_stars_path(profile.username)

    sign_in_as profile
    patch settings_path, params: { user: { profile_visibility: "private", bio: "Private bio", job_title: "Cryptanalyst", country_id: countries(:colombia).id } }

    assert_redirected_to settings_path(anchor: "profile")
    assert_predicate profile.reload, :profile_visibility_private?

    follow_redirect!
    assert_select "select#user_profile_visibility option[selected][value='private']"
    assert_select "#profile_visibility_help span", I18n.t("settings.profile.visibility_help.private", locale: :es)

    get overview_path
    assert_response :success
    assert_select "h1", profile.full_name
    assert_select "#profile_bio", "Private bio"
    assert_select "#profile_job_title", "Cryptanalyst"
    assert_select "#contributions"
    assert_select "##{dom_id(repositories(:secret_notes))}"

    get stars_path
    assert_response :success

    sign_in_as users(:one)
    [true, false].each do |signed_in|
      delete session_path unless signed_in

      [overview_path, repositories_path].each do |path|
        get path
        assert_response :success
        assert_select "title", "#{profile.full_name} (#{profile.username})"
        assert_select "h1", profile.full_name
        assert_select "aside p", "@#{profile.username}"
        assert_select "#profile_job_title, #profile_bio, #profile_country, #contributions", count: 0
        assert_select "nav a[href=?]", repositories_path do
          assert_select "span", text: "1"
        end
        assert_select "nav a[href=?]", stars_path, count: 0
        assert_select "##{dom_id(repositories(:public_notes))}"
        assert_select "##{dom_id(repositories(:secret_notes))}", count: 0
        assert_select "#private_profile_title", count: path == overview_path ? 1 : 0
      end

      get stars_path
      assert_redirected_to overview_path
    end
  end

  test "update clears the selected country" do
    @user.update!(country: countries(:colombia))
    sign_in_as @user

    patch settings_path, params: { user: { country_id: "" } }

    assert_redirected_to settings_path(anchor: "profile")
    assert_nil @user.reload.country
  end

  test "update rejects a country outside the catalog" do
    sign_in_as @user

    patch settings_path, params: { user: { country_id: SecureRandom.uuid } }

    assert_response :unprocessable_entity
    assert_select "select#user_country_id"
    assert_nil @user.reload.country
  end
end
