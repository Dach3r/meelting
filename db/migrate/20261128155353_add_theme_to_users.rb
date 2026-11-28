class AddThemeToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :theme, :string, null: false, default: "system"
    add_check_constraint :users, "theme IN ('system', 'light', 'dark')", name: "users_theme_check"
  end
end
