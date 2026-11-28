require "test_helper"

class Users::StarsControllerTest < ActionDispatch::IntegrationTest
  test "shows an empty state inside the profile" do
    get user_stars_path("alan")

    assert_response :success
    assert_select "#stars_empty h2", "Todavía no hay estrellas"
    assert_select "nav[aria-label='Secciones del perfil'] a[aria-current=page]", text: "Estrellas"
  end
end
