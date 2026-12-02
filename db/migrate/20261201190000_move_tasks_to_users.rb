class MoveTasksToUsers < ActiveRecord::Migration[8.1]
  def up
    add_reference :tasks, :user, type: :uuid, foreign_key: true
    execute <<~SQL
      UPDATE tasks SET user_id = repositories.user_id
      FROM repositories WHERE repositories.id = tasks.repository_id
    SQL
    change_column_null :tasks, :user_id, false
    add_index :tasks, %i[user_id status]

    create_table :task_repositories, id: :uuid do |t|
      t.references :task, type: :uuid, null: false, foreign_key: true, index: false
      t.references :repository, type: :uuid, null: false, foreign_key: true
      t.index %i[task_id repository_id], unique: true
    end
    execute "INSERT INTO task_repositories (task_id, repository_id) SELECT id, repository_id FROM tasks"
    remove_reference :tasks, :repository, foreign_key: true
  end

  def down
    if select_value(<<~SQL)
      SELECT 1 FROM tasks
      LEFT JOIN task_repositories ON task_repositories.task_id = tasks.id
      GROUP BY tasks.id HAVING COUNT(task_repositories.id) <> 1 LIMIT 1
    SQL
      raise ActiveRecord::IrreversibleMigration, "Each task must have exactly one repository to restore the old schema"
    end

    add_reference :tasks, :repository, type: :uuid, foreign_key: true
    execute <<~SQL
      UPDATE tasks SET repository_id = task_repositories.repository_id
      FROM task_repositories WHERE task_repositories.task_id = tasks.id
    SQL
    change_column_null :tasks, :repository_id, false
    add_index :tasks, %i[repository_id status]
    drop_table :task_repositories
    remove_reference :tasks, :user, foreign_key: true
  end
end
