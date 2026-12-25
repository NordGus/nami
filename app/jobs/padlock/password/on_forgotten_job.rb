class Padlock::Password::OnForgottenJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound

  def perform(character)
    return :character_not_found if character.nil?
    return :non_human unless character.human?
    return :character_deleted if character.deleted?

    Padlock::PasswordsMailer.reset(character).deliver_now
  end
end
