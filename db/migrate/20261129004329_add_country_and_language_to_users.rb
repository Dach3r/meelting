class AddCountryAndLanguageToUsers < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      INSERT INTO languages (name, created_at, updated_at)
      VALUES ('spanish', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP),
             ('english', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      ON CONFLICT (LOWER(name)) DO NOTHING
    SQL

    add_reference :users, :language, type: :uuid, foreign_key: true unless column_exists?(:users, :language_id)
    execute <<~SQL
      UPDATE users SET language_id = (SELECT id FROM languages WHERE LOWER(name) = 'spanish')
      WHERE language_id IS NULL
    SQL
    change_column_null :users, :language_id, false

    add_reference :users, :country, type: :uuid, foreign_key: true unless column_exists?(:users, :country_id)
  end

  def down
    remove_reference :users, :country, foreign_key: true
    remove_reference :users, :language, foreign_key: true
  end
end
