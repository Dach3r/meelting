require "test_helper"

class Molecules::AssigneePicker::ComponentTest < ViewComponent::TestCase
  setup do
    @user = users(:one)
  end

  test "lists unassigned and the owner as radios" do
    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user))

    values = page.css('input[type=radio][name="task[assignee]"]').map { |input| input["value"] }
    assert_equal ["", "User:#{@user.id}"], values
    assert page.at_css('input[value=""]')["checked"]
  end

  test "checks the selected assignee" do
    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, selected: "User:#{@user.id}"))

    assert page.at_css(%(input[value="User:#{@user.id}"]))["checked"]
    assert_nil page.at_css('input[value=""]')["checked"]
  end

  test "shows task counts by status for each assignee" do
    @user.tasks.create!(repositories: [repositories(:meelting)], title: "One", assignee: @user)
    @user.tasks.create!(repositories: [repositories(:meelting)], title: "Two", assignee: @user, status: :in_progress)
    counts = @user.tasks.assignee_status_counts

    page = render_inline(Molecules::AssigneePicker::Component.new(user: @user, counts: counts))

    row = page.css("label").find { |label| label.at_css(%(input[value="User:#{@user.id}"])) }
    assert_equal %w[1 1 0 0], row.css("b").map(&:text)
  end
end
