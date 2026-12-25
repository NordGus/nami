class ReplaceLedgersNameUniquenessIndex < ActiveRecord::Migration[8.1]
  def up
    remove_index :ledgers, name: :ledgers_name_uniqueness_constraint
    add_index :ledgers, [ :name, :leader_id ], unique: true, where: "deleted_at IS NULL", name: :ledgers_name_uniqueness_constraint
  end

  def down
    remove_index :ledgers, name: :ledgers_name_uniqueness_constraint
    add_index :ledgers, [ :name, :leader_id ], unique: true, name: :ledgers_name_uniqueness_constraint
  end
end
