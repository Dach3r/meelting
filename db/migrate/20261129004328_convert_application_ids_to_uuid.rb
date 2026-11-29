class ConvertApplicationIdsToUuid < ActiveRecord::Migration[8.1]
  TABLES = %i[users sessions access_tokens licenses repositories provider_credentials].freeze
  REFERENCES = {
    sessions: %i[user],
    access_tokens: %i[user],
    repositories: %i[user license],
    provider_credentials: %i[user]
  }.freeze

  def up
    return if column_exists?(:users, :id, :uuid)

    REFERENCES.each do |table, references|
      references.each { |reference| remove_foreign_key table, column: :"#{reference}_id" }
    end

    TABLES.each do |table|
      change_column_default table, :id, nil
      convert_to_uuid table, :id
      change_column_default table, :id, -> { "gen_random_uuid()" }
    end

    REFERENCES.each do |table, references|
      references.each do |reference|
        column = :"#{reference}_id"
        convert_to_uuid table, column
        add_foreign_key table, reference.to_s.pluralize, column: column
      end
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def convert_to_uuid(table, column)
    change_column table, column, :uuid, using: "md5(#{quote_column_name(column)}::text)::uuid"
  end
end
