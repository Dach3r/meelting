class CreateCountries < ActiveRecord::Migration[8.1]
  def change
    create_table :countries, id: :uuid do |t|
      t.string :name, null: false
      t.string :phone_code, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :countries, "LOWER(name)", unique: true, name: "index_countries_on_lower_name"
  end
end
