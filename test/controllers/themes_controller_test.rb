require "test_helper"

class ThemesControllerTest < ActionDispatch::IntegrationTest
  test "saves the chosen theme and applies it to the page" do
    sign_in_as users(:one)

    patch theme_path, params: { theme: "dark" }, headers: { "HTTP_REFERER" => settings_section_url("preferences") }

    assert_redirected_to settings_section_url("preferences")
    assert users(:one).reload.theme_dark?

    follow_redirect!
    assert_select "html[data-theme=dark]"
    assert_select "#theme button[value=dark][aria-pressed=true]"
  end

  test "returns to the page the theme was changed from" do
    sign_in_as users(:one)

    patch theme_path, params: { theme: "light" }, headers: { "HTTP_REFERER" => runs_url }

    assert_redirected_to runs_url
    assert users(:one).reload.theme_light?
  end

  test "theme buttons switch the page theme without a reload" do
    sign_in_as users(:one)
    get settings_section_path("preferences")

    assert_select "#theme form[data-controller=theme] button[data-action='theme#apply']", count: 3
  end

  test "system theme leaves the page to the OS setting" do
    sign_in_as users(:one)
    get settings_section_path("preferences")

    assert_select "html[data-theme]", count: 0
    assert_select "#theme button[value=system][aria-pressed=true]"
  end

  test "rejects an unknown theme" do
    sign_in_as users(:one)

    patch theme_path, params: { theme: "sepia" }

    assert_response :unprocessable_entity
    assert users(:one).reload.theme_system?
  end

  test "requires authentication" do
    patch theme_path, params: { theme: "dark" }

    assert_redirected_to new_session_path
  end
end
