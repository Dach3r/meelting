class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users, id: :uuid do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :username, null: false
      t.string :email_address, null: false
      t.string :password_digest, null: false
      t.string :bio, limit: 160
      t.string :job_title
      t.string :location, limit: 100
      t.string :time_zone
      t.string :theme, null: false, default: "system"
      t.string :profile_visibility, null: false, default: "public"
      t.references :language, type: :uuid, null: false, foreign_key: true
      t.references :country, type: :uuid, foreign_key: true

      t.timestamps
    end

    add_index :users, :username, unique: true
    add_index :users, :email_address, unique: true

    add_check_constraint :users, "theme IN ('system', 'light', 'dark')", name: "users_theme_check"
    add_check_constraint :users, "profile_visibility IN ('public', 'private')", name: "users_profile_visibility_check"
  end
end
