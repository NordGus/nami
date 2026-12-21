class Session::OnExpiredJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound, report: true
  retry_on ActiveRecord::RecordNotDestroyed, wait: 5.minutes, attempts: :unlimited, report: true

  def perform(session)
    return :session_not_found if session.nil?

    session.destroy!

    :session_destroyed
  end
end
