class RemoveRepositoryFromLabels < ActiveRecord::Migration[8.1]
  def change
    change_column_null :labels, :user_id, false
    remove_reference :labels, :repository, null: false, type: :uuid, foreign_key: true, index: true
    add_index :labels, "user_id, lower(name)", unique: true, name: "index_labels_on_user_and_lower_name"
  end
end
