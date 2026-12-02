class UseAgentNamesAsCatalogKeys < ActiveRecord::Migration[8.1]
  def up
    remove_column :agents, :name
    rename_column :agents, :slug, :name
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Previous display names were replaced by translations"
  end
end
