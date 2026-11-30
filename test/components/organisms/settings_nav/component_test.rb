require "test_helper"

class Organisms::SettingsNav::ComponentTest < ViewComponent::TestCase
  test "lists every section and marks the current one" do
    nav = render_inline(Organisms::SettingsNav::Component.new(section: "preferences"))

    assert_equal %w[a a a a a], nav.at_css("nav").element_children.map(&:name)
    assert_equal ["/settings/preferences"], nav.css("a[aria-current=page]").map { |link_| link_["href"] }
    assert_equal 1, nav.css("a[href='/access_tokens']").size
    assert_equal 1, nav.css("a[href='/settings/ssh_keys']").size
  end

  test "links only show their leading icon and label" do
    nav = render_inline(Organisms::SettingsNav::Component.new(section: "profile"))

    nav.css("nav a").each do |link|
      assert_equal %w[svg span], link.element_children.map(&:name)
    end
  end
end
