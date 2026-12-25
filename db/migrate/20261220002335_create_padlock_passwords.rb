class CreatePadlockPasswords < ActiveRecord::Migration[8.1]
  def change
    create_table :padlock_passwords do |t|
      t.belongs_to :holder, null: false, foreign_key: { to_table: :characters }
      t.belongs_to :replaced_by, null: true, foreign_key: { to_table: :padlock_passwords }
      t.string :key_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :replaced_at
      t.datetime :last_used_at, null: false, default: -> { 'CURRENT_TIMESTAMP' }

      t.timestamps
    end

    add_index :padlock_passwords, :replaced_by_id, unique: true, where: 'replaced_by_id IS NOT NULL', name: :padlock_passwords_replaced_by_id_constraint
    add_index :padlock_passwords, :expires_at, name: :padlock_passwords_expires_at_index
    add_index :padlock_passwords, :replaced_at, name: :padlock_passwords_replaced_at_index
  end
end
