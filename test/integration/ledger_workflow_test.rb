require "test_helper"

class LedgerWorkflowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @adventurer = characters(:adventurer)
    assign_username(@adventurer, "adventurer")
    @personal = ledgers(:personal)
    @guild = ledgers(:guild)
  end

  test "full sign-in, select, switch, create, edit, delete, and sign-out workflow" do
    # 1. Sign in via authentication layout
    get new_session_path
    assert_response :success
    assert_select "[data-layout='authentication']"

    post session_path, params: { username: "adventurer", password: "password123" }
    assert_redirected_to ledgers_path
    follow_redirect!

    # 2. Lands on Ledger selection page (clean header-only layout)
    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[data-layout='ledger-shell']", count: 0
    assert_select "h1", "Ledgers"

    # 3. Select a Ledger -> lands on Selected Ledger shell dashboard
    post select_ledger_path(@personal)
    assert_redirected_to ledger_dashboard_path(@personal)
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-shell']"
    assert_select "aside a#ledger_switcher[href='#{ledgers_path}']", /#{@personal.name}/
    assert_select "main h1", @personal.name

    # 4. Navigate to Ledgers list to switch Selected Ledger
    get ledgers_path
    assert_response :success
    assert_select "##{dom_id(@personal)}", /Selected/
    assert_select "a[href='#{ledger_dashboard_path(@personal)}']", "Open"

    post select_ledger_path(@guild)
    assert_redirected_to ledger_dashboard_path(@guild)
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-shell']"
    assert_select "aside a#ledger_switcher[href='#{ledgers_path}']", /#{@guild.name}/
    assert_select "main h1", @guild.name

    # 5. Create a new Ledger -> selects it and shows name + rich-text description on dashboard
    get new_ledger_path
    assert_response :success
    assert_select "[data-layout='ledger-management']"

    post ledgers_path, params: {
      ledger: {
        name: "Campaign Treasury",
        description: "<p>Shared party gold and upkeep</p>"
      }
    }
    created = Ledger.find_by!(name: "Campaign Treasury", leader: @adventurer)
    assert_redirected_to ledger_dashboard_path(created)
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-shell']"
    assert_select "[role='status']", /Ledger was successfully created/
    assert_select "main h1", "Campaign Treasury"
    assert_match "Shared party gold and upkeep", response.body

    # 6. Edit Ledger from /ledgers (clean management layout, returns to /ledgers)
    get edit_ledger_path(created)
    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[data-layout='ledger-shell']", count: 0

    patch ledger_path(created), params: {
      ledger: {
        name: "Campaign Vault",
        description: "<p>Updated vault notes</p>"
      }
    }
    assert_redirected_to ledgers_path
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[role='status']", /Ledger was successfully updated/
    assert_match "Campaign Vault", response.body
    assert_match "Updated vault notes", response.body

    # 7. Delete Selected Ledger -> soft-deletes, clears session, enqueues cleanup, allows immediate name reuse
    assert_enqueued_with(job: Ledger::OnDeletedJob, args: [ created ]) do
      delete ledger_path(created)
    end
    assert_redirected_to ledgers_path
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[role='status']", /Ledger was successfully deleted/
    assert_no_match "Campaign Vault", response.body

    # Immediate name reuse works before async cleanup runs
    post ledgers_path, params: { ledger: { name: "Campaign Vault" } }
    reused = Ledger.active.find_by!(name: "Campaign Vault", leader: @adventurer)
    assert_redirected_to ledger_dashboard_path(reused)

    # 8. Sign out -> returns to authentication layout
    delete session_path
    assert_redirected_to new_session_path
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='authentication']"
  end
end
