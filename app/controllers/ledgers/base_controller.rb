module Ledgers
  class BaseController < ApplicationController
    layout "ledgers/base"

    before_action :require_active_ledger

    private
      def require_active_ledger
        if Current.ledger.nil?
          redirect_to ledgers_path
        elsif params[:ledger_id].to_i != Current.ledger.id
          redirect_to ledger_dashboard_path(Current.ledger)
        end
      end
  end
end
