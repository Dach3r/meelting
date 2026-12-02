class AddAgentProfilesToAgentRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :agent_runs, :agent_profiles, :jsonb, default: [], null: false
  end
end
