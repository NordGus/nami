class PasswordsController < ApplicationController
  layout "authentication"

  allow_unauthenticated_access
  before_action :set_padlock_password_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "Try again later." }

  def new
  end

  def create
    username_record = Padlock::Username.find_by(key: params[:email_address])
    human = Character.humans.active.find_by(id: username_record&.holder_id)

    Padlock::Password::OnForgottenJob.perform_later(human)

    redirect_to new_session_path, notice: "Password reset instructions sent (if user with that email address exists)."
  end

  def edit
  end

  def update
    new_password = @password.replace_with(*password_params.values_at(:password, :password_confirmation))

    if new_password.persisted?
      new_password.holder.sessions.destroy_all
      redirect_to new_session_path, notice: "Password has been reset."
    elsif new_password.errors.added?(:key, :taken)
      redirect_to edit_password_path(params[:token]), alert: "Password already used in your past #{Padlock::Password::HISTORY_SIZE} passwords."
    else
      redirect_to edit_password_path(params[:token]), alert: "Passwords did not match."
    end
  end

  private
    def set_padlock_password_by_token
      @password = Padlock::Password.active.find_by_key_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
      redirect_to new_password_path, alert: "Password reset link is invalid or has expired."
    end

  def password_params
    params.permit(:password, :password_confirmation)
  end
end
