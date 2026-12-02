class CreateTaskAgents < ActiveRecord::Migration[8.1]
  def change
    create_table :task_agents, id: :uuid do |t|
      t.references :task, type: :uuid, null: false, foreign_key: true
      t.references :account_agent, type: :uuid, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps

      t.index %i[task_id account_agent_id], unique: true
    end
  end
end
