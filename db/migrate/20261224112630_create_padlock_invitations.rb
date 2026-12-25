class CreatePadlockInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :padlock_invitations do |t|
      t.string :key, null: false
      t.belongs_to :holder, null: true, foreign_key: { to_table: :characters }
      t.belongs_to :issuer, null: false, foreign_key: { to_table: :characters }
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :padlock_invitations, :key, unique: true, name: :padlock_invitations_key_uniqueness_constraint
    add_index :padlock_invitations, :holder_id, unique: true, where: "holder_id IS NOT NULL", name: :padlock_invitations_holder_uniqueness_contraint
    add_index :padlock_invitations, :expires_at, name: :padlock_invitations_expires_at_index
    add_index :padlock_invitations, :accepted_at, name: :padlock_invitations_accepted_at_index
    add_index :padlock_invitations, :deleted_at, name: :padlock_invitations_deleted_at_index
  end
end
