require "test_helper"

class SessionTest < ActiveSupport::TestCase
  test "allows creating a session without an active ledger" do
    session = Session.new(character: characters(:adventurer))

    assert session.valid?, session.errors.full_messages.to_sentence
    assert session.save
    assert_nil session.ledger
    assert_predicate session.token, :present?
  end

  test "allows associating an active ledger" do
    session = Session.create!(character: characters(:adventurer), ledger: ledgers(:personal))

    assert_equal ledgers(:personal), session.ledger
  end

  test "activate_ledger! updates the session's active ledger" do
    session = Session.create!(character: characters(:adventurer))

    session.activate_ledger!(ledgers(:personal))

    assert_equal ledgers(:personal), session.reload.ledger
  end

  test "rejects non-human characters" do
    session = Session.new(character: characters(:familiar))

    assert_not session.valid?
    assert session.errors.of_kind?(:character, :non_human)
  end
end
