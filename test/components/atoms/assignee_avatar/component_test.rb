require "test_helper"

class Atoms::AssigneeAvatar::ComponentTest < ViewComponent::TestCase
  test "shows the initial of a user" do
    avatar = render_inline(Atoms::AssigneeAvatar::Component.new(assignee: users(:one), size: 22)).at_css("span")

    assert_equal users(:one).full_name[0].upcase, avatar.text
    assert_includes avatar["style"], "width:22px"
  end

  test "shows a bot icon for an agent" do
    agent = users(:one).agents.create!(name: "OpenCode")
    avatar = render_inline(Atoms::AssigneeAvatar::Component.new(assignee: agent)).at_css("span")

    assert_equal "OpenCode", avatar["aria-label"]
    assert_equal 1, avatar.css("svg").size
  end

  test "shows a placeholder without an assignee" do
    avatar = render_inline(Atoms::AssigneeAvatar::Component.new(assignee: nil)).at_css("span")

    assert_equal "?", avatar.text
    assert_equal I18n.t("tasks.unassigned"), avatar["aria-label"]
  end
end
