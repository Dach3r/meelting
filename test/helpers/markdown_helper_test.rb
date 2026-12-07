require "test_helper"

class MarkdownHelperTest < ActionView::TestCase
  test "renders markdown emphasis, lists and code" do
    html = render_markdown("**bold** and `code`\n\n- one\n- two")

    assert_includes html, "<strong>bold</strong>"
    assert_includes html, "<code>code</code>"
    assert_includes html, "<li>one</li>"
  end

  test "drops raw scripts and unsafe links" do
    html = render_markdown("<script>alert(1)</script>[click](javascript:alert(1))")

    assert_no_match(/<script/i, html)
    assert_no_match(/javascript:/i, html)
  end

  test "returns an empty string for nil" do
    assert_equal "", render_markdown(nil).to_s
  end
end
