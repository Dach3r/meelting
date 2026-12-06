require "test_helper"

class Molecules::ContributionGraph::ComponentTest < ViewComponent::TestCase
  test "draws a year of empty days ending today with month labels" do
    calendar = Contributions::Calendar.call(users(:one), today: Date.new(2026, 11, 27))
    node = render_inline(Molecules::ContributionGraph::Component.new(calendar: calendar, profile: users(:one)))

    days = node.css("a.rounded-\\[4px\\].bg-surface").size
    assert_equal 370, days
    assert_empty node.css("span.invisible")
    labels = node.css("span.whitespace-nowrap").map(&:text).reject(&:blank?)
    assert_equal %w[Dec Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov], labels
    assert_equal %w[0 0 0], node.css("dd").map { it.text.strip }
    assert_includes node.text, "contributions in the last year"
  end

  test "links each day to its activity and marks the selected one" do
    today = Date.new(2026, 11, 27)
    calendar = Contributions::Calendar.call(users(:one), today:)

    node = render_inline(Molecules::ContributionGraph::Component.new(calendar: calendar, profile: users(:one), selected_date: today - 1))

    assert_equal 1, node.css("a[href='/ada?date=2026-11-26#contributions']").size
    assert_equal 1, node.css("a.outline-lime-deep").size
  end

  test "colors days by level and describes them on hover" do
    today = Date.new(2026, 11, 27)
    weeks = Contributions::Calendar.call(users(:one), today:).weeks
    counts = { today => 4, today - 1 => 1 }
    calendar = Contributions::Calendar::Result.new(weeks:, today:, counts:, quartiles: [1, 2, 4], activity: {})

    node = render_inline(Molecules::ContributionGraph::Component.new(calendar: calendar, profile: users(:one)))

    assert_equal %w[5 2 2], node.css("dd").map { it.text.strip }
    assert_equal 1, node.css("a.bg-lime\\/80").size
    assert_equal 1, node.css("a.bg-lime\\/30").size
    assert_equal "4 contributions on November 27, 2026", node.css("a[data-tooltip='4 contributions on November 27, 2026']").first["aria-label"]
  end
end
