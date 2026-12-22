class HomeController < ApplicationController
  def show
    if Current.ledger.present?
      redirect_to ledger_dashboard_path(Current.ledger)
    else
      redirect_to ledgers_path
    end
  end
end
