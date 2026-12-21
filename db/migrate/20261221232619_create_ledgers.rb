class CreateLedgers < ActiveRecord::Migration[8.1]
  def change
    create_table :ledgers do |t|
      t.string :name, null: false
      t.belongs_to :leader, null: false, foreign_key: { to_table: :characters }
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :ledgers, :deleted_at, name: :ledgers_deleted_at_index
    add_index :ledgers, [ :name, :leader_id ], unique: true, name: :ledgers_name_uniqueness_constraint
  end
end
