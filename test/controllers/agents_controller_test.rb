require "test_helper"

class AgentsControllerTest < ActionDispatch::IntegrationTest
  test "creates an agent for the current user" do
    sign_in_as users(:one)

    assert_difference "users(:one).agents.count", 1 do
      post agents_path, params: { agent: { name: "OpenCode" } }
    end

    assert_redirected_to agents_path
  end

  test "cannot manage another user's agents" do
    sign_in_as users(:one)
    agent = users(:two).agents.create!(name: "Private agent")

    assert_no_difference "Agent.count" do
      delete agent_path(agent)
    end

    assert_response :not_found
  end
end
