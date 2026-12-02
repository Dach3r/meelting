class AddProgressToTaskDrafts < ActiveRecord::Migration[8.1]
  def change
    add_column :task_drafts, :status, :string, default: "created", null: false
    add_column :task_drafts, :next_step, :string, default: "details"
    add_index :task_drafts, %i[status updated_at]
    add_check_constraint :task_drafts, "status IN ('created', 'submitted')", name: "task_drafts_status_check"
  end
end
