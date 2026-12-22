require "test_helper"

module Ledgers
  class DashboardsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @adventurer = characters(:adventurer)
      @personal = ledgers(:personal)
      @guild = ledgers(:guild)
      @other_ledger = ledgers(:dungeon_master_ledger)
    end

    test "redirects unauthenticated requests to sign in" do
      get ledger_dashboard_path(@personal)

      assert_redirected_to new_session_path
    end

    test "redirects to ledgers index when Current.ledger is nil" do
      sign_in_as(@adventurer)

      get ledger_dashboard_path(@personal)

      assert_redirected_to ledgers_path
      assert_nil Current.session.reload.ledger_id
    end

    test "redirects to Current.ledger dashboard when ledger_id does not match Current.ledger" do
      sign_in_as(@adventurer)
      Current.session.update!(ledger: @personal)

      get ledger_dashboard_path(@guild)

      assert_redirected_to ledger_dashboard_path(@personal)
      assert_equal @personal.id, Current.session.reload.ledger_id
    end

    test "redirects to Current.ledger dashboard when ledger_id belongs to another character" do
      sign_in_as(@adventurer)
      Current.session.update!(ledger: @personal)

      get ledger_dashboard_path(@other_ledger)

      assert_redirected_to ledger_dashboard_path(@personal)
      assert_equal @personal.id, Current.session.reload.ledger_id
    end

    test "renders dashboard when ledger_id matches Current.ledger" do
      sign_in_as(@adventurer)
      Current.session.update!(ledger: @personal)

      get ledger_dashboard_path(@personal)

      assert_response :success
      assert_match @personal.name, response.body
    end

    test "redirects to ledgers index after active ledger is soft-deleted" do
      sign_in_as(@adventurer)
      Current.session.update!(ledger: @personal)
      @personal.soft_delete!

      get ledger_dashboard_path(@personal)

      assert_redirected_to ledgers_path
    end
  end
end
