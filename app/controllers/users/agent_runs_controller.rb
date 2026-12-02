module Users
  class AgentRunsController < ApplicationController
    include TaskOwnerScoped

    before_action :require_task_owner

    def diff
      run = find_task(params[:user_task_id]).agent_runs.find(params[:id])
      raise ActiveRecord::RecordNotFound if run.diff.blank?

      send_data run.diff, filename: "agent-run-#{run.id}.patch", type: "text/x-diff"
    end

    def approve
      task = find_task(params[:user_task_id])
      run = task.agent_runs.find(params[:id])
      AgentRuns::Publish.call(run, user: Current.user)
      redirect_to user_task_path(@owner.username, task, anchor: "agent-runs"), status: :see_other, notice: t("agent_runs.published")
    rescue AgentRuns::Publish::Rejected => error
      redirect_to user_task_path(@owner.username, task, anchor: "agent-runs"), status: :see_other,
        alert: t("agent_runs.errors.#{error.message}")
    end

    def create
      task = find_task(params[:user_task_id])
      run = AgentRuns::Submit.call(task, test_command: params.expect(agent_run: [:test_command])[:test_command])
      status_message = run.failed? ? { alert: t("agent_runs.errors.queue_unavailable") } : { notice: t("agent_runs.submitted") }
      redirect_to user_task_path(@owner.username, task, anchor: "agent-runs"), status: :see_other, **status_message
    rescue AgentRuns::Submit::Rejected => error
      redirect_to user_task_path(@owner.username, task, anchor: "agent-runs"), status: :see_other,
        alert: t("agent_runs.errors.#{error.message}")
    end
  end
end
