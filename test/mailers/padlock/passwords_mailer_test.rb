require "test_helper"

class Padlock::PasswordsMailerTest < ActionMailer::TestCase
  setup do
    @adventurer = characters(:adventurer)
    Padlock::Username.where(holder: @adventurer).delete_all
    @adventurer.create_username!(key: "adventurer@example.com", last_used_at: Time.current)
  end

  test "reset" do
    mail = Padlock::PasswordsMailer.reset(@adventurer)

    assert_equal "Reset your password", mail.subject
    assert_equal [ "adventurer@example.com" ], mail.to
    assert_equal [ "from@example.com" ], mail.from
    assert_match "reset your password", mail.body.encoded
  end
end
