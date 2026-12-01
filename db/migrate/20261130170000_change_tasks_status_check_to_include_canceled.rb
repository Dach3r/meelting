class ChangeTasksStatusCheckToIncludeCanceled < ActiveRecord::Migration[8.1]
  def up
    remove_check_constraint :tasks, name: "tasks_status_check"
    add_check_constraint :tasks, "status IN ('to_do', 'in_progress', 'blocked', 'completed', 'canceled')", name: "tasks_status_check"
  end

  def down
    remove_check_constraint :tasks, name: "tasks_status_check"
    add_check_constraint :tasks, "status IN ('to_do', 'in_progress', 'blocked', 'completed')", name: "tasks_status_check"
  end
end
