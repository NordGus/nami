require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @adventurer = characters(:adventurer)
    Padlock::Username.where(holder: @adventurer).delete_all
    @adventurer.create_username!(key: "adventurer", last_used_at: Time.current)
  end

  test "new renders authentication layout" do
    get new_session_path

    assert_response :success
    assert_select "[data-layout='authentication']"
    assert_select "form[action='#{session_path}']"
    assert_select "a[href='#{new_password_path}']"
  end

  test "create with valid credentials lands on root which redirects to ledgers" do
    post session_path, params: { username: "adventurer", password: "password123" }

    assert_redirected_to root_url
    assert cookies[:session_id].present?

    follow_redirect!
    assert_redirected_to ledgers_path
  end

  test "create with invalid credentials" do
    post session_path, params: { username: "adventurer", password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as(@adventurer)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end
end
