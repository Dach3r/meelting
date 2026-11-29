require "test_helper"

class HomeRoutingTest < ActionDispatch::IntegrationTest
  test "root without session renders the landing" do
    get root_path
    assert_response :success
    assert_equal "landing", @controller.controller_name
    assert_select "h1", /Build software\s+alongside AI agents/
  end

  test "root with session renders home#show" do
    sign_in_as users(:one)
    get root_path
    assert_response :success
    assert_select "h1", text: /Construye software/, count: 0
    assert_equal "home", @controller.controller_name
  end

  test "root with stale session cookie falls back to the landing" do
    sign_in_as users(:one)
    Session.destroy_all
    get root_path
    assert_equal "landing", @controller.controller_name
  end

  test "root after sign out renders the landing" do
    sign_in_as users(:one)
    sign_out
    get root_path
    assert_equal "landing", @controller.controller_name
  end

  test "routing errors use the visitor language" do
    patch locale_path, params: { locale: "es" }
    get_with_public_errors "/missing/page"

    assert_response :not_found
    assert_select "html[lang=es] title", "No encontramos esta página (404)"
  end

  test "controller errors prefer the account language" do
    sign_in_as users(:one)
    cookies[:locale] = "en"
    get_with_public_errors user_path("missing")

    assert_response :not_found
    assert_select "html[lang=es] title", "No encontramos esta página (404)"
  end

  test "signed in root offers sign out" do
    sign_in_as users(:one)
    get root_path
    assert_select "form[action=?] button", session_path, "Cerrar sesión"
  end

  private

  def get_with_public_errors(path)
    env = Rails.application.env_config
    key = "action_dispatch.show_detailed_exceptions"
    previous = env[key]
    env[key] = false
    get path
  ensure
    env[key] = previous
  end
end
