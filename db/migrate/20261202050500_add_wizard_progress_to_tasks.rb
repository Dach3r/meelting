class AddWizardProgressToTasks < ActiveRecord::Migration[8.1]
  def up
    add_column :tasks, :wizard_step, :string
    add_column :tasks, :wizard_status, :string
    add_column :tasks, :wizard_revision, :bigint, null: false, default: 0
    add_index :tasks, %i[user_id updated_at], where: "status = 'created'", name: "index_unfinished_tasks_by_owner"
    remove_check_constraint :tasks, name: "tasks_status_check"
    add_check_constraint :tasks, "status IN ('created', 'to_do', 'in_progress', 'blocked', 'completed', 'canceled')", name: "tasks_status_check"
  end

  def down
    remove_check_constraint :tasks, name: "tasks_status_check"
    add_check_constraint :tasks, "status IN ('to_do', 'in_progress', 'blocked', 'completed', 'canceled')", name: "tasks_status_check"
    remove_index :tasks, name: "index_unfinished_tasks_by_owner"
    remove_columns :tasks, :wizard_step, :wizard_status, :wizard_revision
  end
end
