require "test_helper"

class Organisms::SettingsNav::ComponentTest < ViewComponent::TestCase
  setup { @user = users(:one) }

  test "lists every section and marks the current one" do
    nav = render_inline(Organisms::SettingsNav::Component.new(user: @user, section: "theme", provider_credential: nil))

    assert_equal 5, nav.css("nav a").size
    assert_equal ["/settings/theme"], nav.css("a[aria-current=page]").map { |link_| link_["href"] }
    assert_equal 1, nav.css("a[href='/access_tokens']").size
  end

  test "shows the current theme and language beside their entries" do
    nav = render_inline(Organisms::SettingsNav::Component.new(user: @user, section: "profile", provider_credential: nil))

    assert_includes nav.css("a[href='/settings/theme']").text, I18n.t("placeholders.settings.themes.#{@user.theme}")
    assert_includes nav.css("a[href='/settings/language']").text, I18n.t("locale_picker.languages.#{I18n.locale}")
  end

  test "flags model keys without a key" do
    nav = render_inline(Organisms::SettingsNav::Component.new(user: @user, section: "profile", provider_credential: nil))

    assert_equal 1, nav.css("a[href='/settings/model_keys'] [role=img]").size
  end

  test "does not flag a verified model key" do
    credential = @user.provider_credentials.build(provider: :deepseek, status: :valid)
    nav = render_inline(Organisms::SettingsNav::Component.new(user: @user, section: "profile", provider_credential: credential))

    assert_empty nav.css("a[href='/settings/model_keys'] [role=img]")
  end
end
