class RemoveRedundantUserIndexFromAccountAgents < ActiveRecord::Migration[8.1]
  def up
    remove_index :account_agents, name: "index_account_agents_on_user_id"
  end

  def down
    add_index :account_agents, :user_id
  end
end
