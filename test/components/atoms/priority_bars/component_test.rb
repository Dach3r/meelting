require "test_helper"

class Atoms::PriorityBars::ComponentTest < ViewComponent::TestCase
  test "fills as many bars as the priority level" do
    { "low" => 1, "medium" => 2, "high" => 3, "urgent" => 4 }.each do |priority_, filled_|
      bars = render_inline(Atoms::PriorityBars::Component.new(priority: priority_)).css("i")

      assert_equal 4, bars.size
      assert_equal filled_, bars.count { |bar_| bar_["class"].split.none?("bg-chip") }
    end
  end

  test "raises on an unknown priority" do
    assert_raises(KeyError) { Atoms::PriorityBars::Component.new(priority: "nope") }
  end
end
