class RemoveRedundantUserIndexFromRepositories < ActiveRecord::Migration[8.1]
  def up
    remove_index :repositories, name: "index_repositories_on_user_id"
  end

  def down
    add_index :repositories, :user_id
  end
end
