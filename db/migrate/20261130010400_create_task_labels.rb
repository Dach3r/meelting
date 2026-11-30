class CreateTaskLabels < ActiveRecord::Migration[8.1]
  def change
    create_table :task_labels, id: :uuid do |t|
      t.references :task, null: false, type: :uuid, foreign_key: true
      t.references :label, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end

    add_index :task_labels, %i[task_id label_id], unique: true
  end
end
