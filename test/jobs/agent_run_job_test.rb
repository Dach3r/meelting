require "test_helper"

class AgentRunJobTest < ActiveJob::TestCase
  setup do
    owner = users(:one)
    repository = repositories(:meelting)
    task = owner.tasks.create!(title: "Run task", repositories: [repository], assignee: owner.agents.create!(name: "OpenCode"))
    @run = task.agent_runs.create!(repository: repository, base_commit: "a" * 40, prompt: task.title, test_command: "true")
  end

  test "records unavailable credentials as a terminal failure and ignores repeated deliveries" do
    AgentRunJob.perform_now(@run.id)
    @run.reload
    assert @run.failed?
    assert_equal "unavailable", @run.failure_reason
    assert_no_changes -> { @run.reload.finished_at } do
      AgentRunJob.perform_now(@run.id)
    end
  end

  test "expires a run interrupted before it could save a result" do
    @run.update!(status: :running, started_at: 17.minutes.ago)
    AgentRunJob.perform_now(@run.id, expire: true)

    assert @run.reload.failed?
    assert_equal "timeout", @run.failure_reason
  end
end
