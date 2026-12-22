require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @adventurer = characters(:adventurer)
    Padlock::Username.where(holder: @adventurer).delete_all
    @adventurer.create_username!(key: "adventurer@example.com", last_used_at: Time.current)
    @password = @adventurer.password
  end

  test "new renders authentication layout" do
    get new_password_path

    assert_response :success
    assert_select "[data-layout='authentication']"
    assert_select "form[action='#{passwords_path}']"
    assert_select "a[href='#{new_session_path}']"
  end

  test "create enqueues forgotten password job for known character" do
    assert_enqueued_with(job: Padlock::Password::OnForgottenJob, args: [ @adventurer ]) do
      post passwords_path, params: { email_address: "adventurer@example.com" }
    end

    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[role='status']", /reset instructions sent/
  end

  test "create for an unknown character redirects with same notice" do
    assert_enqueued_with(job: Padlock::Password::OnForgottenJob, args: [ nil ]) do
      post passwords_path, params: { email_address: "missing-character@example.com" }
    end

    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[role='status']", /reset instructions sent/
  end

  test "edit renders authentication layout with password fields" do
    get edit_password_path(@password.key_reset_token)

    assert_response :success
    assert_select "[data-layout='authentication']"
    assert_select "input[name='password']"
    assert_select "input[name='password_confirmation']"
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_select "[role='alert']", /reset link is invalid/
  end

  test "update replaces active password and clears sessions" do
    @adventurer.sessions.create!(user_agent: "Test", ip_address: "127.0.0.1")

    assert_changes -> { @adventurer.reload.password.id } do
      put password_path(@password.key_reset_token), params: { password: "new-password-123", password_confirmation: "new-password-123" }
      assert_redirected_to new_session_path
    end

    assert_equal 0, @adventurer.sessions.count
    follow_redirect!
    assert_select "[role='status']", /Password has been reset/
  end

  test "update with non matching passwords redirects back with alert" do
    token = @password.key_reset_token

    assert_no_changes -> { @adventurer.reload.password.id } do
      put password_path(token), params: { password: "no", password_confirmation: "match" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_select "[role='alert']", /Passwords did not match/
  end
end
