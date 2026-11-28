class AddLocationToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :location, :string, limit: 100
  end
end
