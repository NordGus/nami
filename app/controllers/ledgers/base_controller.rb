class Ledgers::BaseController < ApplicationController
  before_action :require_selected_ledger
  before_action :has_access_to_ledger?
  before_action :require_active_ledger
  before_action :enforce_selected_ledger

  private

  def require_selected_ledger
    if Current.ledger.nil?
      redirect_to ledgers_path
    end
  end

  def has_access_to_ledger?
    # TODO: When we implement the authorization system, this is the place where first check will take place
  end

  def require_active_ledger
    if Current.ledger.deleted?
      redirect_to ledgers_path
    end
  end

  def enforce_selected_ledger
    unless Current.ledger.id == params[:ledger_id].to_i
      redirect_to ledger_dashboard_path(Current.ledger)
    end
  end
end
