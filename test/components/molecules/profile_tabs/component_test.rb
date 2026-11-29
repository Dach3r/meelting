require "test_helper"

class Molecules::ProfileTabs::ComponentTest < ViewComponent::TestCase
  test "links the three sections and marks the current one" do
    node = render_inline(Molecules::ProfileTabs::Component.new(user: users(:one), current: :repositories, repositories_count: 4))

    assert_equal %w[/ada /ada/repositories /ada/stars], node.css("a").map { it["href"] }
    current = node.css("a[aria-current=page]")
    assert_equal 1, current.size
    assert_equal "Repositories 4", current.text.squish
  end
end
