class CreateAgents < ActiveRecord::Migration[8.1]
  def change
    create_table :agents, id: :uuid do |t|
      t.string :name, null: false
      t.references :user, type: :uuid, null: false, foreign_key: true

      t.timestamps
    end

    add_index :agents, %i[user_id name], unique: true
  end
end
