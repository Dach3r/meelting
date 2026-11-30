class CreateLabels < ActiveRecord::Migration[8.1]
  def change
    create_table :labels, id: :uuid do |t|
      t.string :name, null: false
      t.references :repository, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end

    add_index :labels, "repository_id, lower(name)", unique: true, name: "index_labels_on_repository_and_lower_name"
  end
end
