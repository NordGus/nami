class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions do |t|
      t.references :character, null: false, foreign_key: { to_table: :characters }
      t.string :ip_address
      t.string :user_agent
      t.datetime :last_accessed_at, null: false, default: -> { 'CURRENT_TIMESTAMP' }
      t.datetime :expires_at, null: false, default: -> { 'CURRENT_TIMESTAMP' }

      t.timestamps
    end

    add_index :sessions, :last_accessed_at, name: :sessions_last_accessed_at_index
  end
end
