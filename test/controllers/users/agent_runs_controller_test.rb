require "test_helper"

class Users::AgentRunsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @owner = users(:one)
    @repository = repositories(:meelting)
    activations = [agents(:backend), agents(:frontend)].map { |agent| @owner.account_agents.create!(agent: agent) }
    @task = @owner.tasks.create!(title: "Update README", account_agents: activations, repositories: [@repository])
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
      assert_equal %w[backend frontend], run.agent_profiles.pluck("name")
      run.agent_profiles.each { |profile| assert_equal %w[instructions name], profile.keys.sort }
      assert_includes run.execution_prompt, "# Backend"
      assert_includes run.execution_prompt, "# Frontend"
      @owner.account_agents.destroy_all
      assert_empty @task.reload.account_agents
      assert_equal %w[backend frontend], run.reload.agent_profiles.pluck("name")
      assert_redirected_to user_task_runs_path(@owner.username, @task)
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

    get user_task_runs_path(@owner.username, @task)
    assert_response :success
    assert_select "#agent-runs", text: /Updated the README.*Test output.*\+new content/m
  end

  test "agents and runs share the task layout and tabs" do
    sign_in_as @owner

    get user_task_agents_path(@owner.username, @task)
    assert_response :success
    assert_select "nav[aria-label=?] a[href=?][aria-current=page]", I18n.t("tasks.tabs.label", locale: :es), user_task_agents_path(@owner.username, @task)
    assert_select "nav[aria-label=?] a[href=?]", I18n.t("tasks.tabs.label", locale: :es), user_task_runs_path(@owner.username, @task)

    get @path
    assert_response :success
    assert_select "nav[aria-label=?] a[href=?][aria-current=page]", I18n.t("tasks.tabs.label", locale: :es), @path

    assert_select "aside a[href=?]", user_task_path(@owner.username, @task)

    get user_task_path(@owner.username, @task)
    assert_select "nav[aria-label=?] a[href=?]", I18n.t("tasks.tabs.label", locale: :es), user_task_agents_path(@owner.username, @task)
  end

  test "refreshes the task page when a run changes" do
    run = @task.agent_runs.create!(repository: @repository, base_commit: "a" * 40, prompt: @task.title,
      status: :queued, test_command: "bin/rails test")

    assert_turbo_stream_broadcasts [@task], count: 1 do
      run.update!(status: :running)
    end
  end

  test "offers to retry a failed run with its test command" do
    sign_in_as @owner
    @task.agent_runs.create!(repository: @repository, base_commit: "a" * 40, prompt: @task.title,
      status: :failed, test_command: "bin/rails test", failure_reason: "runner_unavailable")

    get user_task_runs_path(@owner.username, @task)
    assert_select "form[action=?] input[name=?][value=?]", @path, "agent_run[test_command]", "bin/rails test"
    assert_select "form[action=?] button", @path, text: I18n.t("agent_runs.retry", locale: :es)
  end

  test "publishes a tested proposal once after approval and keeps the base branch and file intact" do
    sign_in_as @owner
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "Original\n" })
      run = completed_run
      profile = agents(:backend).execution_profile
      run.update!(agent_profiles: [profile, { "slug" => "designer", "name" => "Designer", "instructions" => "# Designer" }])
      base = run.base_commit
      approval_path = approve_user_task_run_path(@owner.username, @task, run)
      assert_not @repository.git.branch?("agent/#{run.id}")

      get user_task_runs_path(@owner.username, @task)
      assert_select "form[action=?]", approval_path

      assert_difference "PullRequest.count", 1 do
        post approval_path
        assert_redirected_to user_task_runs_path(@owner.username, @task)
      end

      pull_request = run.reload.pull_request
      assert_equal @owner, pull_request.user
      assert_includes pull_request.description.lines.map(&:chomp), "- Backend"
      assert_includes pull_request.description.lines.map(&:chomp), "- Diseño"
      assert_not_includes pull_request.description, profile.fetch("instructions")
      assert_equal ["code_review"], pull_request.labels.pluck(:name)
      assert_equal @repository.default_branch, pull_request.target_branch
      assert_equal base, @repository.head_sha
      source = @repository.commit_for(pull_request.source_branch)
      assert_equal "Original\n", @repository.git.blob_at(base, "README.md")
      assert_equal "Updated\n", @repository.git.blob_at(source, "README.md")

      assert_no_difference "PullRequest.count" do
        post approval_path
      end

      follow_redirect!
      assert_select "a[href=?]", repository_pull_request_path(@owner.username, @repository.slug, pull_request)
      get repository_pull_request_path(@owner.username, @repository.slug, pull_request)
      assert_response :success
      assert_select "header span", text: "Revisión de código"
    end
  end

  test "cannot publish a stale proposal after the target advances" do
    sign_in_as @owner
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "Original\n" })
      run = completed_run
      push_commit(@repository, files: { "other.txt" => "Other change\n" }, message: "Advance target")
      refs = @repository.git.ref_snapshot

      assert_no_difference "PullRequest.count" do
        post approve_user_task_run_path(@owner.username, @task, run)
      end

      assert_nil run.reload.pull_request
      assert_equal refs, @repository.git.ref_snapshot
      assert_equal I18n.t("agent_runs.errors.base_changed", locale: @owner.language.locale), flash[:alert]
    end
  end

  test "only the owner can approve and failed runs cannot be published" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "Original\n" })
      run = completed_run
      path = approve_user_task_run_path(@owner.username, @task, run)

      sign_in_as users(:two)
      post path
      assert_response :not_found

      sign_in_as @owner
      run.update!(status: :failed, test_exit_code: 1)
      assert_no_difference "PullRequest.count" do
        post path
      end
      assert_nil run.reload.pull_request
      assert_not @repository.git.branch?("agent/#{run.id}")
    end
  end

  private

  def completed_run
    patch = <<~PATCH
      diff --git a/README.md b/README.md
      --- a/README.md
      +++ b/README.md
      @@ -1 +1 @@
      -Original
      +Updated
    PATCH
    @task.agent_runs.create!(repository: @repository, base_commit: @repository.head_sha, prompt: @task.title,
      status: :succeeded, test_command: "true", test_exit_code: 0, summary: "Updated the README", diff: patch)
  end
end
