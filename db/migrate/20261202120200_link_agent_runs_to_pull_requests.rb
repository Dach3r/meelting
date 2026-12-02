class LinkAgentRunsToPullRequests < ActiveRecord::Migration[8.1]
  def change
    add_reference :agent_runs, :pull_request, type: :uuid, index: { unique: true }, foreign_key: { on_delete: :nullify }
    add_column :agent_runs, :base_branch, :string
  end
end
