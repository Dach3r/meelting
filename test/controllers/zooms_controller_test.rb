require "test_helper"

class ZoomsControllerTest < ActionDispatch::IntegrationTest
  test "saves the chosen zoom and applies it to the page" do
    sign_in_as users(:one)

    patch zoom_path, params: { zoom: "120" }, headers: { "HTTP_REFERER" => settings_section_url("preferences") }

    assert_redirected_to settings_section_url("preferences")
    assert users(:one).reload.zoom_120?

    follow_redirect!
    assert_select "html[data-zoom=?]", "120"
    assert_select "#zoom button[value=?][aria-pressed=true]", "120"
  end

  test "zoom buttons scale the page without a reload" do
    sign_in_as users(:one)
    get settings_section_path("preferences")

    assert_select "#zoom form[data-controller=zoom] button[data-action='zoom#apply']", count: 5
  end

  test "default zoom leaves the page at 100%" do
    sign_in_as users(:one)
    get settings_section_path("preferences")

    assert_select "html[data-zoom=?]", "100"
    assert_select "#zoom button[value=?][aria-pressed=true]", "100"
  end

  test "rejects an unknown zoom" do
    sign_in_as users(:one)

    patch zoom_path, params: { zoom: "150" }

    assert_response :unprocessable_entity
    assert users(:one).reload.zoom_100?
  end

  test "requires authentication" do
    patch zoom_path, params: { zoom: "90" }

    assert_redirected_to new_session_path
  end
end
