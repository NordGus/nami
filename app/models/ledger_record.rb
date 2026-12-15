class LedgerRecord < ActiveRecord::Base
  self.abstract_class = true

  tenanted :ledger
end
