class MergeLabelsPerUser < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE labels
      SET user_id = repositories.user_id
      FROM repositories
      WHERE repositories.id = labels.repository_id
    SQL

    execute <<~SQL
      CREATE TEMP TABLE label_merge AS
      SELECT labels.id AS label_id,
             FIRST_VALUE(labels.id) OVER (
               PARTITION BY labels.user_id, lower(labels.name)
               ORDER BY labels.created_at, labels.id
             ) AS canonical_id
      FROM labels
    SQL

    execute <<~SQL
      INSERT INTO label_repositories (label_id, repository_id, created_at, updated_at)
      SELECT label_merge.canonical_id, labels.repository_id, NOW(), NOW()
      FROM labels
      JOIN label_merge ON label_merge.label_id = labels.id
      ON CONFLICT DO NOTHING
    SQL

    execute <<~SQL
      DELETE FROM labelings
      USING label_merge
      WHERE labelings.label_id = label_merge.label_id
        AND label_merge.label_id <> label_merge.canonical_id
        AND EXISTS (
          SELECT 1 FROM labelings AS kept
          WHERE kept.labelable_type = labelings.labelable_type
            AND kept.labelable_id = labelings.labelable_id
            AND kept.label_id = label_merge.canonical_id
        )
    SQL

    execute <<~SQL
      UPDATE labelings
      SET label_id = label_merge.canonical_id
      FROM label_merge
      WHERE labelings.label_id = label_merge.label_id
        AND label_merge.label_id <> label_merge.canonical_id
    SQL

    execute <<~SQL
      DELETE FROM labels
      USING label_merge
      WHERE labels.id = label_merge.label_id
        AND label_merge.label_id <> label_merge.canonical_id
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
