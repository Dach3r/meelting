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
    assert_select "nav a[aria-current=page][href=?]", settings_section_path("preferences")
    assert_select "#user_first_name", count: 0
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
    patch settings_path, params: { user: { first_name: "Augusta", bio: "  Poetical science ", country_id: countries(:colombia).id, username: "hacked" } }

    assert_redirected_to settings_path(anchor: "profile")
    @user.reload
    assert_equal "Augusta", @user.first_name
    assert_equal "Poetical science", @user.bio
    assert_equal countries(:colombia), @user.country
    assert_equal "ada", @user.username
  end

  test "update with invalid data re-renders the form" do
    sign_in_as @user
    patch settings_path, params: { user: { first_name: "", bio: "x" * 161 } }

    assert_response :unprocessable_entity
    assert_select "#error_explanation li", 2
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
