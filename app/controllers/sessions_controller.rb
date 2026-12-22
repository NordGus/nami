class SessionsController < ApplicationController
  layout "authentication"

  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Try again later." }

  def new
  end

  def create
    if (character = Character.authenticate(*session_params.values_at(:username, :password)))
      start_new_session_for character
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "You'll shall not pass!"
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private

  def session_params
    params.permit(:username, :password, :totp)
  end
end
