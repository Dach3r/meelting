require "test_helper"

class Molecules::ContributionGraph::ComponentTest < ViewComponent::TestCase
  test "draws a year of empty days ending today with month labels" do
    node = render_inline(Molecules::ContributionGraph::Component.new(today: Date.new(2026, 11, 27)))

    days = node.css("span.rounded-\\[3px\\].bg-surface").size - 1
    assert_equal 370, days
    assert_equal 1, node.css("span.invisible").size
    labels = node.css("span.whitespace-nowrap").map(&:text).reject(&:blank?)
    assert_equal %w[dic ene feb mar abr may jun jul ago sep oct nov], labels
  end
end
