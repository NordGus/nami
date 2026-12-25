class AddLedgerIdToSessions < ActiveRecord::Migration[8.1]
  def change
    add_reference :sessions, :ledger, null: true, foreign_key: { to_table: :ledgers }
  end
end
