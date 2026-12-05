class RemoveRedundantUserIndexFromTasks < ActiveRecord::Migration[8.1]
  def up
    remove_index :tasks, name: "index_tasks_on_user_id"
  end

  def down
    add_index :tasks, :user_id
  end
end
