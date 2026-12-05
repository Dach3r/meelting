class AddWizardStepCheckToTasks < ActiveRecord::Migration[8.1]
  def up
    add_check_constraint :tasks,
      "wizard_step IS NULL OR wizard_step IN ('repositories', 'details', 'classification', 'assignee')",
      name: "tasks_wizard_step_check"
  end

  def down
    remove_check_constraint :tasks, name: "tasks_wizard_step_check"
  end
end
