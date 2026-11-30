class CreatePullRequestComments < ActiveRecord::Migration[8.1]
  def change
    create_table :pull_request_comments, id: :uuid do |t|
      t.text :body, null: false
      t.references :user, null: false, type: :uuid, foreign_key: true
      t.references :pull_request, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end
  end
end
