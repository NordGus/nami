class Padlock::PasswordsMailer < ApplicationMailer
  def reset(character)
    @character = character

    mail subject: "Reset your password", to: character.username.key
  end
end
