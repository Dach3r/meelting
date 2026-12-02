class CreateAccountAgents < ActiveRecord::Migration[8.1]
  def change
    create_table :account_agents, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, foreign_key: true
      t.references :agent, type: :uuid, null: false, foreign_key: true
      t.timestamps

      t.index %i[user_id agent_id], unique: true
    end
  end
end
