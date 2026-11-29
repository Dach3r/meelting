require "test_helper"

class Atoms::Avatar::ComponentTest < ViewComponent::TestCase
  test "renders the initials with the name as label and a stable colour" do
    avatar = render_inline(Atoms::Avatar::Component.new(name: "Camila Rojas")).at_css("span[role=img]")

    assert_equal "CR", avatar.text
    assert_equal "Camila Rojas", avatar["aria-label"]
    assert_equal render_inline(Atoms::Avatar::Component.new(name: "Camila Rojas")).at_css("span")["class"], avatar["class"]
  end

  test "falls back to a placeholder without a name" do
    assert_equal "?", render_inline(Atoms::Avatar::Component.new(name: "")).at_css("span").text
  end
end
