class CreateTaskComments < ActiveRecord::Migration[8.1]
  def change
    create_table :task_comments, id: :uuid do |t|
      t.text :body, null: false
      t.references :task, null: false, type: :uuid, foreign_key: true
      t.references :user, null: false, type: :uuid, foreign_key: true

      t.timestamps
    end
  end
end
