class MoveTaskDraftsIntoTasks < ActiveRecord::Migration[8.1]
  def up
    add_column :tasks, :wizard_step, :string
    add_column :tasks, :wizard_status, :string
    add_column :tasks, :wizard_revision, :bigint, null: false, default: 0
    add_index :tasks, %i[user_id updated_at], where: "status = 'created'", name: "index_unfinished_tasks_by_owner"
    remove_check_constraint :tasks, name: "tasks_status_check"
    add_check_constraint :tasks, "status IN ('created', 'to_do', 'in_progress', 'blocked', 'completed', 'canceled')", name: "tasks_status_check"

    execute <<~SQL
      WITH migrated AS (
        INSERT INTO tasks (user_id, status, title, description, priority, assignee_type, assignee_id,
                           wizard_step, wizard_status, wizard_revision, created_at, updated_at)
        SELECT drafts.user_id, 'created', LEFT(COALESCE(drafts.values->>'title', ''), 200),
               COALESCE(drafts.values->>'description', ''),
               CASE WHEN drafts.values->>'priority' IN ('low', 'medium', 'high', 'urgent')
                    THEN drafts.values->>'priority' ELSE 'medium' END,
               CASE WHEN agents.id IS NOT NULL THEN 'Agent'
                    WHEN drafts.values->>'assignee' = 'User:' || drafts.user_id::text THEN 'User' END,
               COALESCE(agents.id, CASE WHEN drafts.values->>'assignee' = 'User:' || drafts.user_id::text THEN drafts.user_id END),
               CASE WHEN drafts.step IN ('repositories', 'details', 'classification', 'assignee')
                    THEN drafts.step ELSE 'repositories' END,
               CASE WHEN drafts.values->>'status' IN ('to_do', 'in_progress', 'blocked', 'completed')
                    THEN drafts.values->>'status' ELSE 'to_do' END,
               drafts.revision, drafts.created_at, drafts.updated_at
        FROM task_drafts drafts
        LEFT JOIN agents ON agents.user_id = drafts.user_id AND 'Agent:' || agents.id::text = drafts.values->>'assignee'
        WHERE drafts.status = 'created'
        RETURNING id, user_id
      ), links AS (
        INSERT INTO task_repositories (task_id, repository_id)
        SELECT migrated.id, repositories.id FROM migrated
        JOIN task_drafts drafts ON drafts.user_id = migrated.user_id
        JOIN repositories ON repositories.user_id = migrated.user_id AND repositories.archived_at IS NULL
          AND (drafts.values->'repository_ids') ? repositories.id::text
        RETURNING task_id, repository_id
      )
      INSERT INTO labelings (labelable_type, labelable_id, label_id, created_at, updated_at)
      SELECT 'Task', migrated.id, labels.id, drafts.created_at, drafts.updated_at
      FROM migrated JOIN task_drafts drafts ON drafts.user_id = migrated.user_id
      JOIN links ON links.task_id = migrated.id
      JOIN labels ON labels.repository_id = links.repository_id AND (drafts.values->'label_ids') ? labels.id::text;
    SQL

    drop_table :task_drafts
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Multiple task wizards per owner cannot be represented by one draft row"
  end
end
