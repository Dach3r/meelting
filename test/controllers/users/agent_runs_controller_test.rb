require "test_helper"

class Users::AgentRunsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @owner = users(:one)
    @repository = repositories(:meelting)
    @agent = @owner.agents.create!(name: "OpenCode")
    @task = @owner.tasks.create!(title: "Update README", assignee: @agent, repositories: [@repository])
    @path = user_task_runs_path(@owner.username, @task)
  end

  test "queues a pinned run and rejects a second active run" do
    sign_in_as @owner
    @owner.provider_credentials.create!(provider: :deepseek, api_key: "test-key")
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "Original\n" })

      assert_enqueued_jobs 1, only: AgentRunJob do
        post @path, params: { agent_run: { test_command: "test -f README.md" } }
        post @path, params: { agent_run: { test_command: "test -f README.md" } }
      end

      run = @task.agent_runs.sole
      assert run.queued?
      assert_equal @repository.head_sha, run.base_commit
      assert_equal "test -f README.md", run.test_command
      assert_redirected_to user_task_path(@owner.username, @task, anchor: "agent-runs")
    end
  end

  test "another user cannot queue runs for this task" do
    sign_in_as users(:two)
    assert_no_enqueued_jobs do
      post @path, params: { agent_run: { test_command: "true" } }
    end
    assert_response :not_found
    assert_empty @task.agent_runs
  end

  test "renders private run results on the task" do
    sign_in_as @owner
    @task.agent_runs.create!(repository: @repository, base_commit: "a" * 40, prompt: @task.title,
      status: :failed, test_command: "false", test_exit_code: 1, summary: "Updated the README",
      test_output: "Test output", diff: "+new content", failure_reason: "tests_failed")

    get user_task_path(@owner.username, @task)
    assert_response :success
    assert_select "#agent-runs", text: /Updated the README.*Test output.*\+new content/m
  end
end
