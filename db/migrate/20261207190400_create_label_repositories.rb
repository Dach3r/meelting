class CreateLabelRepositories < ActiveRecord::Migration[8.1]
  def change
    create_table :label_repositories, id: :uuid do |t|
      t.references :label, null: false, type: :uuid, foreign_key: true
      t.references :repository, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end

    add_index :label_repositories, %i[label_id repository_id], unique: true, name: "index_label_repositories_on_label_and_repository"
  end
end
