class GlobalizeAgents < ActiveRecord::Migration[8.1]
  def up
    add_column :agents, :slug, :string
    change_column_null :agents, :user_id, true

    execute <<~SQL
      INSERT INTO agents (slug, name, created_at, updated_at)
      VALUES ('backend', 'Backend', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
             ('frontend', 'Frontend', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
             ('product', 'Product', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
             ('general', 'General', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
    SQL

    execute <<~SQL
      INSERT INTO account_agents (user_id, agent_id, created_at, updated_at)
      SELECT DISTINCT legacy.user_id, catalog.id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM agents legacy
      JOIN agents catalog ON catalog.slug = CASE lower(btrim(legacy.name))
        WHEN 'backend' THEN 'backend'
        WHEN 'frontend' THEN 'frontend'
        WHEN 'product' THEN 'product'
        ELSE 'general'
      END
      WHERE legacy.user_id IS NOT NULL
    SQL

    execute <<~SQL
      INSERT INTO task_agents (task_id, account_agent_id, created_at, updated_at)
      SELECT tasks.id, account_agents.id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM tasks
      JOIN agents legacy ON legacy.id = tasks.assignee_id AND legacy.user_id = tasks.user_id
      JOIN agents catalog ON catalog.slug = CASE lower(btrim(legacy.name))
        WHEN 'backend' THEN 'backend'
        WHEN 'frontend' THEN 'frontend'
        WHEN 'product' THEN 'product'
        ELSE 'general'
      END
      JOIN account_agents ON account_agents.user_id = tasks.user_id AND account_agents.agent_id = catalog.id
      WHERE tasks.assignee_type = 'Agent'
    SQL

    execute "UPDATE tasks SET assignee_id = NULL, assignee_type = NULL WHERE assignee_type = 'Agent'"
    execute "DELETE FROM agents WHERE user_id IS NOT NULL"

    remove_reference :agents, :user, foreign_key: true, type: :uuid
    change_column_null :agents, :slug, false
    add_index :agents, :slug, unique: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Global profiles can represent multiple legacy agents"
  end
end
