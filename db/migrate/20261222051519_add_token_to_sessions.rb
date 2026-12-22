class AddTokenToSessions < ActiveRecord::Migration[8.1]
  class MigrationSession < ActiveRecord::Base
    self.table_name = "sessions"
  end

  def up
    add_column :sessions, :token, :string

    MigrationSession.reset_column_information
    MigrationSession.where(token: nil).find_each do |session|
      session.update_columns(token: SecureRandom.base58(64))
    end

    change_column_null :sessions, :token, false
    add_index :sessions, :token, unique: true, name: :sessions_token_uniqueness_index
  end

  def down
    remove_index :sessions, name: :sessions_token_uniqueness_index
    remove_column :sessions, :token
  end
end
