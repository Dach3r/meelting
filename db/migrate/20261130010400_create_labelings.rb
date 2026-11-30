class CreateLabelings < ActiveRecord::Migration[8.1]
  def change
    create_table :labelings, id: :uuid do |t|
      t.references :label, null: false, type: :uuid, foreign_key: true
      t.references :labelable, null: false, polymorphic: true, type: :uuid

      t.timestamps
    end

    add_index :labelings, %i[labelable_type labelable_id label_id], unique: true, name: "index_labelings_on_labelable_and_label"
  end
end
