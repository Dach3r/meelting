class RemoveRedundantTaskIndexFromTaskAgents < ActiveRecord::Migration[8.1]
  def up
    remove_index :task_agents, name: "index_task_agents_on_task_id"
  end

  def down
    add_index :task_agents, :task_id
  end
end
