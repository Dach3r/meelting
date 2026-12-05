class RemoveRedundantLabelableIndexFromLabelings < ActiveRecord::Migration[8.1]
  def up
    remove_index :labelings, name: "index_labelings_on_labelable"
  end

  def down
    add_index :labelings, %i[labelable_type labelable_id], name: "index_labelings_on_labelable"
  end
end
