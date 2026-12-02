require "test_helper"

class Molecules::AssigneePicker::ComponentTest < ViewComponent::TestCase
  setup do
    @user = users(:one)
    @agent = @user.agents.create!(name: "OpenCode")
  end

  test "lists unassigned, the owner and agents as radios" do
    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, agents: [@agent]))

    values = page.css('input[type=radio][name="task[assignee]"]').map { |input| input["value"] }
    assert_equal ["", "User:#{@user.id}", "Agent:#{@agent.id}"], values
    assert page.at_css('input[value=""]')["checked"]
  end

  test "checks the selected assignee" do
    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, agents: [@agent], selected: "Agent:#{@agent.id}"))

    assert page.at_css(%(input[value="Agent:#{@agent.id}"]))["checked"]
    assert_nil page.at_css('input[value=""]')["checked"]
  end

  test "shows task counts by status for each assignee" do
    @user.tasks.create!(repositories: [repositories(:meelting)], title: "One", assignee: @agent)
    @user.tasks.create!(repositories: [repositories(:meelting)], title: "Two", assignee: @agent, status: :in_progress)
    counts = @user.tasks.assignee_status_counts

    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, agents: [@agent], counts: counts))

    row = page.css("label").find { |label| label.at_css(%(input[value="Agent:#{@agent.id}"])) }
    assert_equal %w[1 1 0 0], row.css("b").map(&:text)
  end

  test "disables agents when they cannot be assigned" do
    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, agents: [@agent], agents_enabled: false))

    assert page.at_css(%(input[value="Agent:#{@agent.id}"]))["disabled"]
    assert_nil page.at_css(%(input[value="User:#{@user.id}"]))["disabled"]
  end
end
