class AddAgentRunsStatusCheck < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :agent_runs, "status IN ('queued', 'running', 'succeeded', 'failed')", name: "agent_runs_status_check"
  end
end
