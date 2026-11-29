require "test_helper"

class Organisms::InboxList::ComponentTest < ViewComponent::TestCase
  test "renders one row per item with a single action and the kind label" do
    items = Workspace::PlaceholderData.items(:inbox)
    list = render_inline(Organisms::InboxList::Component.new(items: items, preview: true, assign_href: "/x", repositories_href: "/ada/repositories"))

    assert_equal 3, list.css("li").size
    list.css("li").each { |row_| assert_equal 1, row_.css("a").size }
    assert_equal %w[Failed Merge Approve], list.css("li").map { |row_| row_.text[/Failed|Merge|Approve/] }
    assert_includes list.css("section").text, "Preview data"
  end

  test "shows at most one flag and no flag on failed rows" do
    items = Workspace::PlaceholderData.items(:inbox)
    list = render_inline(Organisms::InboxList::Component.new(items: items, preview: true, assign_href: "/x", repositories_href: "/ada/repositories"))

    assert_includes list.css("li").to_a.find { |row_| row_.text.include?("Merge") }.text, "Modifies .project/"
    assert_not_includes list.css("li").first.text, "Tests failed"
  end

  test "omits the preview label for real data" do
    items = Workspace::PlaceholderData.items(:inbox)
    list = render_inline(Organisms::InboxList::Component.new(items: items, preview: false, assign_href: "/x", repositories_href: "/ada/repositories"))

    assert_not_includes list.text, "Preview data"
  end

  test "renders the empty state with the assign link" do
    list = render_inline(Organisms::InboxList::Component.new(items: [], preview: false, assign_href: "/ada/repositories/meelting/issues", repositories_href: "/ada/repositories"))

    assert_equal "Nothing needs you", list.css("h3").text
    assert_equal "/ada/repositories/meelting/issues", list.css("a").first["href"]
    assert_equal "Assign an issue", list.css("a").first.text.strip
  end
end
