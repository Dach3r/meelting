class AddLabelableTypeCheckToLabelings < ActiveRecord::Migration[8.1]
  def up
    add_check_constraint :labelings,
      "labelable_type IN ('Task', 'PullRequest')",
      name: "labelings_labelable_type_check"
  end

  def down
    remove_check_constraint :labelings, name: "labelings_labelable_type_check"
  end
end
