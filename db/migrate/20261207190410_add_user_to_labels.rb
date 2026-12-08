class AddUserToLabels < ActiveRecord::Migration[8.1]
  def change
    add_reference :labels, :user, null: true, type: :uuid, foreign_key: true
  end
end
