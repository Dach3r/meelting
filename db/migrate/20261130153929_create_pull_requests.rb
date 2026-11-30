class CreatePullRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :pull_requests, id: :uuid do |t|
      t.string :title, null: false
      t.string :source_branch, null: false
      t.string :target_branch, null: false
      t.text :description
      t.references :user, null: false, type: :uuid, foreign_key: true
      t.references :repository, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end
  end
end
