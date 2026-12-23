class Ledgers::DashboardsController < Ledgers::BaseController
  def show
    @ledger = Current.ledger
  end
end
