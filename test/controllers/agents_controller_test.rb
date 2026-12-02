require "test_helper"

class AgentsControllerTest < ActionDispatch::IntegrationTest
  test "shows the global catalog and activates a profile once for the current account" do
    sign_in_as users(:one)
    agent = agents(:backend)

    get agents_path
    assert_select "h2 a[href=?]", agent_path(agent), text: agent.name

    assert_difference "users(:one).account_agents.count", 1 do
      assert_no_difference "Agent.count" do
        2.times { post agent_activation_path(agent) }
      end
    end

    assert_redirected_to agents_path
  end

  test "renders the Markdown profile before activation" do
    sign_in_as users(:one)

    agent = agents(:backend)
    agent.update!(instructions: "# Backend\n\nReview the **API contract**.")
    get agent_path(agent)

    assert_response :success
    assert_select "a[href=?]", agents_path
    assert_select "article h1", "Backend"
    assert_select "article p strong", "API contract"
  end

  test "deactivation removes only the current account's task selections" do
    owner = users(:one)
    other = users(:two)
    agent = agents(:backend)
    activation = owner.account_agents.create!(agent: agent)
    other_activation = other.account_agents.create!(agent: agent)
    task = owner.tasks.create!(title: "Use Backend", account_agents: [activation])
    sign_in_as owner

    delete agent_activation_path(agent)

    assert_redirected_to agents_path
    assert_empty task.reload.account_agents
    assert other.account_agents.exists?(other_activation.id)
    assert Agent.exists?(agent.id)
  end
end
