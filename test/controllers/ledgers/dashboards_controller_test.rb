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

    test "renders dashboard in active ledger shell with sidebar, switcher, navigation, and description" do
      sign_in_as(@adventurer)
      @personal.update!(description: "<p>Monthly household budget notes</p>")
      Current.session.update!(ledger: @personal)

      get ledger_dashboard_path(@personal)

      assert_response :success
      assert_select "[data-layout='ledger-shell']"
      assert_select "[data-controller='sidebar']"
      assert_select "button[data-action='click->sidebar#handleOpen']"
      assert_select "aside" do
        assert_select "[data-controller='ledger-switcher'][data-ledger-switcher-url-value='#{ledgers_path(format: :turbo_stream)}']"
        assert_select "#ledger_switcher_list"
        assert_select "summary", /#{@personal.name}/
        assert_select "nav a[href='#{ledger_dashboard_path(@personal)}']", /Dashboard/
        assert_select "nav a[href='#{edit_ledger_path(@personal)}']", /Ledger settings/
        assert_select "form[action='#{session_path}'] button", /Sign out/
        assert_match @adventurer.name, response.body
      end
      assert_select "main h1", @personal.name
      assert_match "Monthly household budget notes", response.body
      assert_select "[data-testid='upcoming-modules']"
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
