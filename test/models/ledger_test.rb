require "test_helper"

class LedgerTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  test "active scope includes only ledgers without deleted_at" do
    active_ledgers = Ledger.active

    assert_includes active_ledgers, ledgers(:personal)
    assert_not_includes active_ledgers, ledgers(:deleted_ledger)
  end

  test "deleted scope includes only ledgers with deleted_at" do
    deleted_ledgers = Ledger.deleted

    assert_includes deleted_ledgers, ledgers(:deleted_ledger)
    assert_not_includes deleted_ledgers, ledgers(:personal)
  end

  test "deleted? reflects deleted_at presence" do
    assert_not ledgers(:personal).deleted?
    assert ledgers(:deleted_ledger).deleted?
  end

  test "prevents duplicate active ledger name for the same leader" do
    duplicate = Ledger.new(name: ledgers(:personal).name, leader: characters(:adventurer))

    assert_not duplicate.valid?
    assert duplicate.errors.of_kind?(:name, :taken)
  end

  test "allows different leaders to share the same active ledger name" do
    ledger = Ledger.new(name: ledgers(:personal).name, leader: characters(:other_adventurer))

    assert ledger.valid?, ledger.errors.full_messages.to_sentence
    assert ledger.save
  end

  test "allows a leader to reuse a soft-deleted ledger name" do
    reused = Ledger.new(name: ledgers(:deleted_ledger).name, leader: characters(:adventurer))

    assert reused.valid?, reused.errors.full_messages.to_sentence
    assert reused.save
  end

  test "enforces partial unique index for active ledgers at the database level" do
    duplicate = Ledger.new(name: ledgers(:personal).name, leader: characters(:adventurer))

    assert_raises(ActiveRecord::RecordNotUnique) do
      duplicate.save!(validate: false)
    end
  end

  test "soft_delete! marks deleted_at, nullifies referencing sessions, and enqueues OnDeletedJob" do
    ledger = ledgers(:personal)
    other_ledger = ledgers(:guild)
    affected_session = Session.create!(character: characters(:adventurer), ledger: ledger)
    unaffected_session = Session.create!(character: characters(:adventurer), ledger: other_ledger)

    assert_enqueued_with(job: Ledger::OnDeletedJob, args: [ ledger ]) do
      ledger.soft_delete!
    end

    assert ledger.reload.deleted?
    assert_nil affected_session.reload.ledger_id
    assert_equal other_ledger.id, unaffected_session.reload.ledger_id

    reused = Ledger.create!(name: ledger.name, leader: ledger.leader)
    assert_predicate reused, :persisted?
  end

  test "soft_delete! is idempotent when already deleted" do
    ledger = ledgers(:deleted_ledger)
    original_deleted_at = ledger.deleted_at

    assert_no_enqueued_jobs(only: Ledger::OnDeletedJob) do
      ledger.soft_delete!
    end

    assert_equal original_deleted_at, ledger.reload.deleted_at
  end
end
