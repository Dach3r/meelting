class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks, id: :uuid do |t|
      t.string :title, null: false
      t.string :status, null: false, default: "to_do"
      t.string :priority, null: false, default: "medium"
      t.text :description, null: false, default: ""
      t.references :assignee, polymorphic: true, type: :uuid
      t.references :repository, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end

    add_index :tasks, %i[repository_id status]

    add_check_constraint :tasks, "status IN ('to_do', 'in_progress', 'blocked', 'completed')", name: "tasks_status_check"
    add_check_constraint :tasks, "priority IN ('low', 'medium', 'high', 'urgent')", name: "tasks_priority_check"
  end
end
