require "test_helper"

class Users::StarsControllerTest < ActionDispatch::IntegrationTest
  test "shows an empty state inside the profile" do
    get user_stars_path("alan")

    assert_response :success
    assert_select "#stars_empty h2", "No stars yet"
    assert_select "#stars_empty a:not([href])", "Explore"
    assert_select "nav[aria-label='Profile sections'] a[aria-current=page]", text: "Stars"
  end
end
