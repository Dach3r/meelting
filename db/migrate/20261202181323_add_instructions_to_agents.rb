class AddInstructionsToAgents < ActiveRecord::Migration[8.1]
  def change
    add_column :agents, :instructions, :text, null: false, default: ""
    change_column_default :agents, :instructions, from: "", to: nil
  end
end
