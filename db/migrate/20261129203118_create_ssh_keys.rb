class CreateSshKeys < ActiveRecord::Migration[8.1]
  def change
    create_table :ssh_keys, id: :uuid do |t|
      t.string :name, null: false
      t.string :fingerprint, null: false
      t.text :public_key, null: false
      t.references :user, type: :uuid, null: false, foreign_key: true

      t.timestamps
    end

    add_index :ssh_keys, :fingerprint, unique: true
  end
end
