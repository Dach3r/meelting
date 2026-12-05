class AddWizardStatusCheckToTasks < ActiveRecord::Migration[8.1]
  def up
    add_check_constraint :tasks,
      "wizard_status IS NULL OR wizard_status IN ('to_do', 'in_progress', 'blocked', 'completed')",
      name: "tasks_wizard_status_check"
  end

  def down
    remove_check_constraint :tasks, name: "tasks_wizard_status_check"
  end
end
