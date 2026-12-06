require "test_helper"

class Molecules::ContributionGraph::ComponentTest < ViewComponent::TestCase
  test "draws a year of empty days ending today with month labels" do
    calendar = Contributions::Calendar.call(users(:one), today: Date.new(2026, 11, 27))
    node = render_inline(Molecules::ContributionGraph::Component.new(calendar: calendar))

    days = node.css("span.rounded-\\[4px\\].bg-surface").size - 1
    assert_equal 370, days
    assert_equal 1, node.css("span.invisible").size
    labels = node.css("span.whitespace-nowrap").map(&:text).reject(&:blank?)
    assert_equal %w[Dec Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov], labels
    assert_equal %w[0 0 0], node.css("dd").map { it.text.strip }
    assert_includes node.text, "contributions in the last year"
  end

  test "colors days by level and describes them on hover" do
    today = Date.new(2026, 11, 27)
    weeks = Contributions::Calendar.call(users(:one), today:).weeks
    counts = { today => 4, today - 1 => 1 }
    calendar = Contributions::Calendar::Result.new(weeks:, today:, counts:, quartiles: [1, 2, 4])

    node = render_inline(Molecules::ContributionGraph::Component.new(calendar: calendar))

    assert_equal %w[5 2 2], node.css("dd").map { it.text.strip }
    assert_equal 1, node.css("span[role=img].bg-lime\\/80").size
    assert_equal 1, node.css("span[role=img].bg-lime\\/30").size
    assert_equal "4 contributions on November 27, 2026", node.css("span[data-tooltip='4 contributions on November 27, 2026']").first["aria-label"]
  end
end
