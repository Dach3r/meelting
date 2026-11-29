require "test_helper"

class AuthLayoutTest < ActionDispatch::IntegrationTest
  test "auth screens share the auth layout with the public header only" do
    [new_session_path, new_registration_path, new_password_path].each do |path|
      get path

      assert_response :success
      assert_select "body > nav", count: 0
      assert_select "form[action=?]", locale_path, count: 0
    end
  end

  test "a sign in error appears in a dismissible toast" do
    post session_path, params: { username: "nobody", password: "wrong" }
    follow_redirect!

    assert_select "body > #flash_toasts[data-turbo-temporary]" do
      assert_select "#alert[role=alert]", text: "Try another username or password."
      assert_select "button[data-action='toast#dismiss'][aria-label]"
    end

    get new_session_path
    assert_select "#flash_toasts", count: 0
  end

  test "sign in page sets its own title" do
    get new_session_path

    assert_select "title", I18n.t("auth.sessions.new.title")
  end
end
