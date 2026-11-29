require "test_helper"

class LandingTest < ActionDispatch::IntegrationTest
  test "guests see the landing hero" do
    get root_path

    assert_response :success
    assert_select "main section h1"
  end

  test "landing uses its own light header" do
    get root_path

    assert_select "body > header nav", count: 1
    assert_select "body > header nav a[href=?]", new_session_path
    assert_select "body > nav", false
  end

  test "landing defaults to english even with an unsupported cookie" do
    cookies[:locale] = "fr"
    get root_path

    assert_select "html[lang=en]"
    assert_select "title", I18n.t("landing.title", name: ApplicationHelper::APP_NAME, locale: :en)
  end

  test "guests can change locale and invalid selections keep the previous choice" do
    get root_path
    assert_select "html[lang=en]"
    assert_select "form[action=?] button[name=locale][value=es]", locale_path

    patch locale_path, params: { locale: "es" }
    assert_response :see_other
    assert_equal "es", cookies[:locale]

    patch locale_path, params: { locale: "fr" }
    assert_response :unprocessable_entity
    get root_path
    assert_select "html[lang=es]"
  end

  test "signed in users get the home instead of the landing" do
    sign_in_as users(:one)
    get root_path

    assert_equal "home", @controller.controller_name
    assert_select "html[lang=es]"
    assert_select "main section h1", false
  end

  test "account language takes precedence and changes persist after signing out" do
    user = users(:one)
    cookies[:locale] = "en"
    sign_in_as user
    get settings_path
    assert_select "html[lang=es]"
    assert_equal "es", cookies[:locale]

    patch locale_path, params: { locale: "en" }
    assert_response :see_other
    assert_equal languages(:english), user.reload.language
    assert_equal "en", cookies[:locale]

    sign_out
    follow_redirect!
    assert_select "html[lang=en]"
  end

  test "layout preloads the fonts and sets the brand title" do
    get root_path

    assert_select "link[rel=preload][as=font][type='font/woff2']"
    assert_select "title", /Meelting/
  end
end
