require "test_helper"

class Padlock::PasswordsMailerTest < ActionMailer::TestCase
  setup do
    @adventurer = characters(:adventurer)
    assign_username(@adventurer, "adventurer@example.com")
  end

  test "reset" do
    mail = Padlock::PasswordsMailer.reset(@adventurer)

    assert_equal "Reset your password", mail.subject
    assert_equal [ "adventurer@example.com" ], mail.to
    assert_equal [ "from@example.com" ], mail.from
    assert_match "reset your password", mail.body.encoded
  end
end
