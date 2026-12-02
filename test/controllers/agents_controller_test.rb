require "test_helper"

class AgentsControllerTest < ActionDispatch::IntegrationTest
  test "shows the global catalog and activates a profile once for the current account" do
    sign_in_as users(:one)
    agent = agents(:backend)

    get agents_path
    assert_select "#agents-select-title"
    assert_select "nav a[href=?] span.min-w-0 > span:first-child", agent_path(agent), text: agent.name

    assert_difference "users(:one).account_agents.count", 1 do
      assert_no_difference "Agent.count" do
        2.times { post agent_activation_path(agent) }
      end
    end

    assert_redirected_to agent_path(agent)
  end

  test "lists and activates the new catalog profiles" do
    sign_in_as users(:one)
    load Rails.root.join("db/seeds/agents.seeds.rb")
    get agents_path

    %w[architect designer qa reviewer security devops database documentation orchestrator].each do |slug|
      agent = Agent.find_by!(slug: slug)
      assert_select "nav a[href=?] span.min-w-0 > span:first-child", agent_path(agent), text: agent.name
      %i[en es].each { |locale| assert I18n.exists?("agents.profiles.#{slug}", locale, fallback: false) }
    end

    orchestrator = Agent.find_by!(slug: "orchestrator")
    post agent_activation_path(orchestrator)
    assert users(:one).account_agents.exists?(agent: orchestrator)
  end

  test "updates shipped instructions and preserves local edits" do
    general = Agent.create!(slug: "general", name: "General", instructions: <<~MARKDOWN)
      # General

      Implement the task using existing repository conventions. Verify the affected behavior and report what you tested, which checks could not run, and any remaining decisions.
    MARKDOWN
    backend = agents(:backend)
    edited_instructions = "# Custom Backend"
    backend.update!(instructions: edited_instructions)

    load Rails.root.join("db/seeds/agents.seeds.rb")

    assert_match(/\A# General Software Engineer/, general.reload.instructions)
    assert_equal edited_instructions, backend.reload.instructions
  end

  test "renders the Markdown profile before activation" do
    sign_in_as users(:one)

    agent = agents(:backend)
    agent.update!(instructions: "# Backend\n\nReview the **API contract**.")
    get agent_path(agent)

    assert_response :success
    assert_select "a[href=?]", agents_path
    assert_select "nav a[aria-current=page][href=?]", agent_path(agent)
    assert_select "#agents-select-title", count: 0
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

    assert_redirected_to agent_path(agent)
    assert_empty task.reload.account_agents
    assert other.account_agents.exists?(other_activation.id)
    assert Agent.exists?(agent.id)
  end
end
