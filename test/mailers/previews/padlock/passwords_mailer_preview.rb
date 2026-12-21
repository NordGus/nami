# Preview all emails at http://localhost:3000/rails/mailers/padlock/passwords_mailer
class Padlock::PasswordsMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/padlock/passwords_mailer/reset
  def reset
    Padlock::PasswordsMailer.reset
  end
end
