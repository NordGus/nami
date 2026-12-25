require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  setup do
    @adventurer = characters(:adventurer)
    @personal = ledgers(:personal)
  end

  test "redirects unauthenticated requests to sign in" do
    get root_path

    assert_redirected_to new_session_path
  end

  test "redirects to ledgers index when Current.ledger is nil" do
    sign_in_as(@adventurer)

    get root_path

    assert_redirected_to ledgers_path
  end

  test "redirects to selected ledger dashboard when Current.ledger is present" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    get root_path

    assert_redirected_to ledger_dashboard_path(@personal)
  end
end
