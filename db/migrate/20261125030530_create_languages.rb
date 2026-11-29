class CreateLanguages < ActiveRecord::Migration[8.1]
  def change
    create_table :languages, id: :uuid do |t|
      t.string :name, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :languages, "LOWER(name)", unique: true, name: "index_languages_on_lower_name"
  end
end
