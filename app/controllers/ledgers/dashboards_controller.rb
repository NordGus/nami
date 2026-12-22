module Ledgers
  class DashboardsController < BaseController
    def show
      @ledger = Current.ledger
    end
  end
end
