require "test_helper"

class LedgersControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @adventurer = characters(:adventurer)
    @dungeon_master = characters(:dungeon_master)
    @personal = ledgers(:personal)
    @guild = ledgers(:guild)
    @other_ledger = ledgers(:dungeon_master_ledger)
    @deleted_ledger = ledgers(:deleted_ledger)
  end

  test "redirects unauthenticated requests to sign in" do
    get ledgers_path

    assert_redirected_to new_session_path
  end

  test "index lists only active ledgers led by Current.character in clean management layout" do
    sign_in_as(@adventurer)

    get ledgers_path

    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[data-layout='ledger-shell']", count: 0
    assert_select "header", /Nami/
    assert_select "header", /#{@adventurer.name}/
    assert_select "header form[action='#{session_path}'] button", /Sign out/
    assert_select "a[href='#{new_ledger_path}']"
    assert_select "form[action='#{select_ledger_path(@personal)}']"
    assert_select "a[href='#{edit_ledger_path(@personal)}']"
    assert_select "form[action='#{ledger_path(@personal)}'] button[data-turbo-confirm]"
    assert_match @personal.name, response.body
    assert_match @guild.name, response.body
    assert_no_match @other_ledger.name, response.body
    assert_no_match @deleted_ledger.name, response.body
  end

  test "index responds to turbo_stream with active ledgers for switcher" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    get ledgers_path(format: :turbo_stream)

    assert_response :success
    assert_equal Mime[:turbo_stream].to_s, response.media_type
    assert_select "turbo-stream[action='replace'][target='ledger_switcher_list']"
    assert_select "form[action='#{select_ledger_path(@personal)}']"
    assert_select "form[action='#{select_ledger_path(@guild)}']"
    assert_select "a[href='#{ledgers_path}']"
    assert_select "a[href='#{new_ledger_path}']"
    assert_match @personal.name, response.body
    assert_match @guild.name, response.body
    assert_no_match @other_ledger.name, response.body
    assert_no_match @deleted_ledger.name, response.body
  end

  test "new renders form with name and rich text description in clean management layout" do
    sign_in_as(@adventurer)

    get new_ledger_path

    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "input[name='ledger[name]']"
    assert_select "lexxy-editor[name='ledger[description]']"
  end

  test "create assigns Current.character as leader, activates ledger on session, and redirects to dashboard" do
    sign_in_as(@adventurer)

    assert_difference -> { @adventurer.led_ledgers.active.count }, 1 do
      post ledgers_path, params: {
        ledger: {
          name: "Expedition Fund",
          description: "<p>Supplies and rations</p>",
          leader_id: @dungeon_master.id
        }
      }
    end

    created = Ledger.order(:id).last
    assert_equal "Expedition Fund", created.name
    assert_equal @adventurer, created.leader
    assert_includes created.description.to_plain_text, "Supplies and rations"
    assert_equal created.id, Current.session.reload.ledger_id
    assert_redirected_to ledger_dashboard_path(created)
  end

  test "create with invalid params renders unprocessable_content" do
    sign_in_as(@adventurer)

    assert_no_difference "Ledger.count" do
      post ledgers_path, params: { ledger: { name: "" } }
    end

    assert_response :unprocessable_content
    assert_nil Current.session.reload.ledger_id
  end

  test "edit renders for active ledger led by Current.character in clean management layout" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    get edit_ledger_path(@personal)

    assert_response :success
    assert_select "[data-layout='ledger-management']"
    assert_select "[data-layout='ledger-shell']", count: 0
    assert_select "input[name='ledger[name]'][value='#{@personal.name}']"
    assert_select "lexxy-editor[name='ledger[description]']"
    assert_select "form[action='#{ledger_path(@personal)}'] button[data-turbo-confirm]"
  end

  test "edit returns not_found for another character's ledger" do
    sign_in_as(@adventurer)

    get edit_ledger_path(@other_ledger)

    assert_response :not_found
  end

  test "edit returns not_found for deleted ledger" do
    sign_in_as(@adventurer)

    get edit_ledger_path(@deleted_ledger)

    assert_response :not_found
  end

  test "update modifies name and description and redirects to ledgers index when not active" do
    sign_in_as(@adventurer)

    patch ledger_path(@personal), params: {
      ledger: { name: "Personal Vault", description: "<p>Updated notes</p>" }
    }

    assert_redirected_to ledgers_path
    @personal.reload
    assert_equal "Personal Vault", @personal.name
    assert_includes @personal.description.to_plain_text, "Updated notes"
  end

  test "update redirects to ledger dashboard when updating the active ledger" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    patch ledger_path(@personal), params: {
      ledger: { name: "Personal Vault" }
    }

    assert_redirected_to ledger_dashboard_path(@personal)
    assert_equal "Personal Vault", @personal.reload.name
  end

  test "update with invalid params renders unprocessable_content" do
    sign_in_as(@adventurer)

    patch ledger_path(@personal), params: { ledger: { name: "" } }

    assert_response :unprocessable_content
    assert_equal "Personal", @personal.reload.name
  end

  test "update returns not_found for another character's ledger" do
    sign_in_as(@adventurer)

    patch ledger_path(@other_ledger), params: { ledger: { name: "Hijacked" } }

    assert_response :not_found
    assert_equal "Master Ledger", @other_ledger.reload.name
  end

  test "select updates Current.session ledger and redirects to dashboard" do
    sign_in_as(@adventurer)

    post select_ledger_path(@guild)

    assert_equal @guild.id, Current.session.reload.ledger_id
    assert_redirected_to ledger_dashboard_path(@guild)
  end

  test "select returns not_found for another character's ledger" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    post select_ledger_path(@other_ledger)

    assert_response :not_found
    assert_equal @personal.id, Current.session.reload.ledger_id
  end

  test "select returns not_found for deleted ledger" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    post select_ledger_path(@deleted_ledger)

    assert_response :not_found
    assert_equal @personal.id, Current.session.reload.ledger_id
  end

  test "destroy soft-deletes ledger, clears session, enqueues cleanup job, and redirects to ledgers" do
    sign_in_as(@adventurer)
    Current.session.update!(ledger: @personal)

    assert_no_difference "Ledger.count" do
      assert_enqueued_with(job: Ledger::OnDeletedJob, args: [ @personal ]) do
        delete ledger_path(@personal)
      end
    end

    assert_redirected_to ledgers_path
    assert @personal.reload.deleted?
    assert_nil Current.session.reload.ledger_id
  end

  test "destroy returns not_found for another character's ledger" do
    sign_in_as(@adventurer)

    assert_no_enqueued_jobs(only: Ledger::OnDeletedJob) do
      delete ledger_path(@other_ledger)
    end

    assert_response :not_found
    assert_not @other_ledger.reload.deleted?
  end

  test "destroy returns not_found for already deleted ledger" do
    sign_in_as(@adventurer)

    assert_no_enqueued_jobs(only: Ledger::OnDeletedJob) do
      delete ledger_path(@deleted_ledger)
    end

    assert_response :not_found
  end

  test "show route is not exposed" do
    sign_in_as(@adventurer)

    get "/ledgers/#{@personal.id}"

    assert_response :not_found
  end
end
