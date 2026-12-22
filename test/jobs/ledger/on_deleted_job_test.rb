require "test_helper"

class Ledger::OnDeletedJobTest < ActiveJob::TestCase
  test "destroys a soft-deleted ledger and its rich-text description" do
    ledger = ledgers(:deleted_ledger)
    ledger.update!(description: "Archived campaign notes")
    rich_text_id = ledger.rich_text_description.id

    result = Ledger::OnDeletedJob.perform_now(ledger)

    assert_equal :ledger_destroyed, result
    assert_not Ledger.exists?(ledger.id)
    assert_not ActionText::RichText.exists?(rich_text_id)
  end

  test "does not destroy an active ledger" do
    ledger = ledgers(:personal)

    result = Ledger::OnDeletedJob.perform_now(ledger)

    assert_equal :ledger_not_deleted, result
    assert Ledger.exists?(ledger.id)
  end

  test "returns :ledger_not_found when ledger is nil" do
    result = Ledger::OnDeletedJob.perform_now(nil)

    assert_equal :ledger_not_found, result
  end
end
