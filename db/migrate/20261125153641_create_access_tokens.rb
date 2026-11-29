class CreateAccessTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :access_tokens, id: :uuid do |t|
      t.string :name, null: false
      t.string :token_digest, null: false
      t.string :scopes, array: true, null: false, default: []
      t.datetime :last_used_at
      t.datetime :expires_at
      t.datetime :revoked_at
      t.references :user, type: :uuid, null: false, foreign_key: true

      t.timestamps
    end

    add_index :access_tokens, :token_digest, unique: true
  end
end
