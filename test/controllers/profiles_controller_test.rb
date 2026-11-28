require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "requires authentication" do
    get edit_profile_path
    assert_redirected_to new_session_path
  end

  test "edit shows the current user's fields" do
    sign_in_as @user
    get edit_profile_path

    assert_response :success
    assert_select "#user_first_name[value=?]", "Ada"
    assert_select "textarea#user_bio[maxlength='160']"
    assert_select "#user_location"
  end

  test "update saves the profile and returns to it" do
    sign_in_as @user
    patch profile_path, params: { user: { first_name: "Augusta", bio: "  Poetical science ", location: "London", username: "hacked" } }

    assert_redirected_to user_path("ada")
    @user.reload
    assert_equal "Augusta", @user.first_name
    assert_equal "Poetical science", @user.bio
    assert_equal "London", @user.location
    assert_equal "ada", @user.username
  end

  test "update with invalid data re-renders the form" do
    sign_in_as @user
    patch profile_path, params: { user: { first_name: "", bio: "x" * 161 } }

    assert_response :unprocessable_entity
    assert_select "#error_explanation li", 2
  end
end
