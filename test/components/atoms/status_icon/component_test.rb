require "test_helper"

class Atoms::StatusIcon::ComponentTest < ViewComponent::TestCase
  test "labels the icon with the translated status and colours it" do
    icon = render_inline(Atoms::StatusIcon::Component.new(status: "blocked")).at_css("svg")

    assert_equal I18n.t("tasks.statuses.blocked"), icon["aria-label"]
    assert_includes icon["class"], "text-danger"
  end

  test "completed draws a filled circle with a check" do
    icon = render_inline(Atoms::StatusIcon::Component.new(status: "completed", size: 13)).at_css("svg")

    assert_equal "13", icon["width"]
    assert_equal 1, icon.css("path").size
  end

  test "raises on an unknown status" do
    assert_raises(KeyError) { Atoms::StatusIcon::Component.new(status: "nope") }
  end
end
