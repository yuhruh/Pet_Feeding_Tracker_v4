require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create(email_address: "example@email.com", password: "password", password_confirmation: "password", username: "John Doe", timezone: "Asia/Taipei")
  end

  test "should get edit" do
    post session_url, params: { email_address: @user.email_address, password: "password" }
    get edit_users_url
    assert_response :success
  end

  test "should not get edit when not logged in" do
    get edit_users_url
    assert_redirected_to new_session_url
  end

  test "should update user" do
    post session_url, params: { email_address: @user.email_address, password: "password" }
    patch users_url, params: { user: { username: "new_username", password: "password", password_confirmation: "password", current_password: "password" } }
    assert_redirected_to users_path
    @user.reload
    assert_equal "new_username", @user.username
  end

  test "should not update user when not logged in" do
    patch users_url, params: { user: { username: "new_username", password: "password", password_confirmation: "password" } }
    assert_redirected_to new_session_url
  end

  test "should destroy user" do
    post session_url, params: { email_address: @user.email_address, password: "password" }
    assert_difference("User.count", -1) do
      delete users_url
    end
    assert_redirected_to "/home"
  end

  test "should not destroy user when not logged in" do
    assert_no_difference("User.count") do
      delete users_url
    end
    assert_redirected_to new_session_url
  end

  test "should not update user's time zone, crafted or not: that would move the saved meals" do
    post session_url, params: { email_address: @user.email_address, password: "password" }
    patch users_url, params: { user: { timezone: "Asia/Taipei') DESC; DROP TABLE users; --" } }
    patch users_url, params: { user: { timezone: "Europe/Madrid" } }
    assert_equal "Asia/Taipei", @user.reload.timezone
  end
end

class AccountPageTest < ActionDispatch::IntegrationTest
  test "the account page groups the account, settings and a delete row" do
    user = users(:one)
    log_in_as(user)
    get users_url(locale: :en)
    assert_response :success

    assert_select "#account h1", text: "Userone"
    assert_select "#account a[href=?]", edit_users_path(locale: :en), text: "Edit"
    assert_select "#account li", text: /Email\s+one@example\.com\s+✓/
    assert_select "#account li", text: /Time zone\s+Asia\/Taipei/
    assert_select "#account a[href=?]", pets_path(locale: :en), text: /Cats\s+#{user.owned_pets.first.petname.capitalize}/
    assert_select "#account a[href=?]", household_path(locale: :en), text: /My household\s+Owner/
    %w[#sign-in-methods #reminder-channel #drive-backup #devices].each { |section| assert_select "#account #{section}" }
    assert_select "#account a[href=?][data-turbo-method=delete][data-turbo-confirm]", users_path(locale: :en), text: "Delete my account…"
  end

  test "an unconfirmed address gets a warning row with the resend button" do
    user = users(:one)
    user.update_column(:email_confirmed_at, nil)
    log_in_as(user)
    get users_url(locale: :en)

    assert_select "#email_unconfirmed", text: /Not confirmed yet/
    assert_select "#email_unconfirmed button", text: "Send the link again"
  end
end
