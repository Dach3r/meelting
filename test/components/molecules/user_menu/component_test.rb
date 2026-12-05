require "test_helper"

class Molecules::UserMenu::ComponentTest < ViewComponent::TestCase
  test "expanded menu links the user card to the profile and offers settings" do
    menu = render_inline(Molecules::UserMenu::Component.new(user: users(:one)))

    assert_equal "A", menu.css("a[href='/ada'] span[aria-hidden]").text.strip
    assert_includes menu.css("a[href='/ada']").text, "Ada Lovelace"
    assert_includes menu.css("a[href='/ada']").text, "@ada"
    assert_equal 1, menu.css("a[href='/settings']").size
    assert_empty menu.css("details")
  end

  test "expanded menu signs out only after confirming in a dialog" do
    menu = render_inline(Molecules::UserMenu::Component.new(user: users(:one)))

    assert_equal 1, menu.css("dialog form[action='/session'] button[type=submit]").size
    assert_includes menu.css("dialog h2").text, "Sign out?"
    assert_equal 1, menu.css("button[data-action='confirmation-dialog#open']").size
    assert_equal 1, menu.css("form[action='/session'] button[type=submit]").size
  end

  test "compact menu repeats the name and username inside the panel" do
    menu = render_inline(Molecules::UserMenu::Component.new(user: users(:one), compact: true))

    assert_equal "A", menu.css("summary span[aria-hidden]").text.strip
    assert_not_includes menu.css("summary").text, "Ada Lovelace"
    assert_includes menu.css("details > div").text, "Ada Lovelace"
    assert_includes menu.css("details > div").text, "@ada"
    assert_equal 1, menu.css("details[data-controller=dropdown]").size
    assert_equal 1, menu.css("form[action='/session'] button").size
  end
end
