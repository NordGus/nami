class Ledger::OnDeletedJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound, report: true
  retry_on ActiveRecord::RecordNotDestroyed, wait: 5.minutes, attempts: :unlimited, report: true

  def perform(ledger)
    return :ledger_not_found if ledger.nil?
    return :ledger_not_deleted unless ledger.deleted?

    ledger.destroy!

    :ledger_destroyed
  end
end
