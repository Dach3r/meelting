class AddProfileVisibilityToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :profile_visibility, :string, default: "public", null: false
    add_check_constraint :users, "profile_visibility IN ('public', 'private')", name: "users_profile_visibility_check"
  end
end
