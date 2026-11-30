require "test_helper"

class Molecules::ExpiryPicker::ComponentTest < ViewComponent::TestCase
  def render_picker(token)
    render_inline(Molecules::ExpiryPicker::Component.new(form: ActionView::Helpers::FormBuilder.new(:access_token, token, vc_test_controller.view_context, {}), attribute: :expires_at, label: "Expiry"))
  end

  test "selects never when the token has no expiry" do
    node = render_picker(AccessToken.new)

    assert_equal "true", node.css("button[data-days='']").first["aria-pressed"]
    assert_equal "This token never expires.", node.css("[data-expiry-picker-target=hint]").text
  end

  test "offers the presets and shows the chosen date" do
    node = render_picker(AccessToken.new(expires_at: Time.zone.local(2027, 1, 5, 12)))

    assert_equal %w[7 30 90 365], node.css("button[data-days]").map { _1["data-days"] }.reject(&:empty?)
    assert_includes node.css("[data-expiry-picker-target=hint]").text, "2027"
    assert_not_empty node.css("input[type=hidden][name='access_token[expires_at]']")
  end
end
