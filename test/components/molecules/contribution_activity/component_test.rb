require "test_helper"

class Molecules::ContributionActivity::ComponentTest < ViewComponent::TestCase
  test "lists the commits, tasks and pull requests of the selected day" do
    today = Date.new(2026, 11, 27)
    weeks = Contributions::Calendar.call(users(:one), today:).weeks
    activity = { today => { commits: { "meelting" => 2 }, tasks: ["Write the spec"], pull_requests: ["Fix tooltip"] } }
    calendar = Contributions::Calendar::Result.new(weeks:, today:, counts: { today => 4 }, quartiles: [1, 2, 4], activity:)

    node = render_inline(Molecules::ContributionActivity::Component.new(calendar: calendar, date: today, profile: users(:one)))

    assert_includes node.text, "Created 2 commits"
    assert_includes node.text, "meelting"
    assert_includes node.text, "Created 1 task"
    assert_includes node.text, "Write the spec"
    assert_includes node.text, "Opened 1 pull request"
    assert_includes node.text, "Fix tooltip"
  end

  test "says when the selected day has no contributions" do
    today = Date.new(2026, 11, 27)
    calendar = Contributions::Calendar.call(users(:one), today:)

    node = render_inline(Molecules::ContributionActivity::Component.new(calendar: calendar, date: today, profile: users(:one)))

    assert_includes node.text, "No contributions on this day"
  end

  test "closes the panel by returning to the graph without a selected day" do
    today = Date.new(2026, 11, 27)
    calendar = Contributions::Calendar.call(users(:one), today:)

    node = render_inline(Molecules::ContributionActivity::Component.new(calendar: calendar, date: today, profile: users(:one)))

    assert_equal 1, node.css("a[href='/ada#contributions']").size
    assert_equal 1, node.css("a[href='/ada#contributions'][aria-label='Close']").size
  end

  test "highlights the selected day above its activity" do
    today = Date.new(2026, 11, 27)
    calendar = Contributions::Calendar.call(users(:one), today:)

    node = render_inline(Molecules::ContributionActivity::Component.new(calendar: calendar, date: today, profile: users(:one)))

    assert_includes node.text, "Day activity"
    assert_equal "November 27, 2026", node.css("h3").text.strip
  end
end
