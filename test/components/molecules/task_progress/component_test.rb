require "test_helper"

class Molecules::TaskProgress::ComponentTest < ViewComponent::TestCase
  test "marks the steps before the current one as done and the current one as current" do
    node = render_inline(Molecules::TaskProgress::Component.new(status: "in_progress"))

    items = node.css("ol li")
    assert_equal 3, items.size
    assert_equal "step", items[1]["aria-current"]
    assert_nil items[0]["aria-current"]
    assert_includes items[0].at_css("span")["class"], "bg-lime"
    assert_includes items[2].at_css("span")["class"], "bg-chip"
  end

  test "fills the track up to the current step" do
    node = render_inline(Molecules::TaskProgress::Component.new(status: "completed"))

    assert_includes node.css("div[style]").first["style"], "calc((100% - 10px) * 1.0)"
  end

  test "shows only the status for blocked tasks" do
    node = render_inline(Molecules::TaskProgress::Component.new(status: "blocked"))

    assert_empty node.css("ol")
    assert_includes node.text, I18n.t("tasks.statuses.blocked")
  end
end
