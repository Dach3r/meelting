require "test_helper"

class Molecules::RepositoryTabs::ComponentTest < ViewComponent::TestCase
  test "links the six sections and marks the current one" do
    node = render_inline(Molecules::RepositoryTabs::Component.new(repository: repositories(:meelting), current: :issues))

    assert_equal %w[
      /ada/repositories/meelting
      /ada/repositories/meelting/issues
      /ada/repositories/meelting/pull_requests
      /ada/repositories/meelting/agents
      /ada/repositories/meelting/actions
      /ada/repositories/meelting/settings
    ], node.css("a").map { it["href"] }
    assert_empty node.css("li").first.text.squish
    assert_nil node.css("li").first["title"]
    current = node.css("a[aria-current=page]")
    assert_equal 1, current.size
    assert_equal "Issues", current.text.squish
  end
end
