require "test_helper"

class LedgerWorkflowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @adventurer = characters(:adventurer)
    Padlock::Username.where(holder: @adventurer).delete_all
    @adventurer.create_username!(key: "adventurer", last_used_at: Time.current)
    @personal = ledgers(:personal)
    @guild = ledgers(:guild)
  end

  test "full sign-in, select, switch, create, edit, delete, and sign-out workflow" do
    # 1. Sign in via authentication layout
    get new_session_path
    assert_response :success
    assert_select "[data-layout='authentication']"

    post session_path, params: { username: "adventurer", password: "password123" }
    assert_redirected_to root_url
    follow_redirect!
    assert_redirected_to ledgers_path
    follow_redirect!

    # 2. Lands on Ledger selection page (clean header-only layout)
    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[data-layout='ledger-shell']", count: 0
    assert_select "h1", "Ledgers"

    # 3. Select a Ledger -> lands on active Ledger shell dashboard
    post select_ledger_path(@personal)
    assert_redirected_to ledger_dashboard_path(@personal)
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-shell']"
    assert_select "aside summary", /#{@personal.name}/
    assert_select "main h1", @personal.name

    # 4. Lazy-load switcher via GET /ledgers.turbo_stream
    get ledgers_path(format: :turbo_stream)
    assert_response :success
    assert_equal Mime[:turbo_stream].to_s, response.media_type
    assert_select "turbo-stream[action='replace'][target='ledger_switcher_list']"
    assert_select "form[action='#{select_ledger_path(@guild)}']"
    assert_select "a[href='#{ledgers_path}']"
    assert_select "a[href='#{new_ledger_path}']"

    # 5. Switch active Ledger
    post select_ledger_path(@guild)
    assert_redirected_to ledger_dashboard_path(@guild)
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='ledger-shell']"
    assert_select "aside summary", /#{@guild.name}/
    assert_select "main h1", @guild.name

    # 6. Create a new Ledger -> activates it and shows name + rich-text description on dashboard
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

    # 7. Edit Ledger via Ledger settings (clean management layout, no sidebar)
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
    assert_redirected_to ledger_dashboard_path(created)
    follow_redirect!

    assert_response :success
    assert_select "[role='status']", /Ledger was successfully updated/
    assert_select "main h1", "Campaign Vault"
    assert_match "Updated vault notes", response.body

    # 8. Delete active Ledger -> soft-deletes, clears session, enqueues cleanup, allows immediate name reuse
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

    # 9. Sign out -> returns to authentication layout
    delete session_path
    assert_redirected_to new_session_path
    follow_redirect!

    assert_response :success
    assert_select "[data-layout='authentication']"
  end
end
