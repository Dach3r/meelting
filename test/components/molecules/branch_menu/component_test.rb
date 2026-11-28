require "test_helper"

class Molecules::BranchMenu::ComponentTest < ViewComponent::TestCase
  test "lists branches linking to each ref and marks the current and default ones" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", branches: %w[feature main]))

    assert_includes node.css("summary").text, "feature"
    assert_equal ["/ada/repositories/meelting?ref=feature", "/ada/repositories/meelting"], node.css("a").map { |link_| link_["href"] }
    assert_equal "true", node.css("a").first["aria-current"]
    assert_includes node.css("a").last.text, "por defecto"
  end
end
