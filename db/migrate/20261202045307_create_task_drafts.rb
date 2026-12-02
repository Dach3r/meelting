class CreateTaskDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :task_drafts do |t|
      t.string :step, null: false, default: "repositories"
      t.jsonb :values, null: false, default: {}
      t.bigint :revision, null: false, default: 0
      t.references :user, type: :uuid, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }

      t.timestamps
    end
  end
end
