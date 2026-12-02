class CreateAgentRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :agent_runs, id: :uuid do |t|
      t.string :base_commit, null: false
      t.string :status, null: false, default: "queued"
      t.string :failure_reason
      t.text :prompt, null: false
      t.text :test_command, null: false
      t.text :summary
      t.binary :diff
      t.text :test_output
      t.integer :test_exit_code
      t.datetime :started_at
      t.datetime :finished_at
      t.references :task, type: :uuid, null: false, foreign_key: true
      t.references :repository, type: :uuid, foreign_key: { on_delete: :nullify }

      t.timestamps
    end

    add_index :agent_runs, :task_id, unique: true, where: "status IN ('queued', 'running')", name: "index_agent_runs_on_active_task"
  end
end
