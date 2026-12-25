class CreatePadlockUsernames < ActiveRecord::Migration[8.1]
  def change
    create_table :padlock_usernames do |t|
      t.text :key, null: false, index: { unique: true, name: :padlock_usernames_key_index }
      t.datetime :last_used_at
      t.belongs_to :holder, null: false, foreign_key: { to_table: :characters }

      t.timestamps
    end

    add_index :padlock_usernames, :holder_id, unique: true, name: :padlock_usernames_holder_uniqueness_index
  end
end
