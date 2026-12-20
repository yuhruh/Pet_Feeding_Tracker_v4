require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "should get new" do
    get new_registrations_url
    assert_response :success
  end

  test "should create user" do
    assert_difference("User.count") do
      post registrations_url, params: { user: { username: "new_user", email_address: "new_user@example.com", email_address_confirmation: "new_user@example.com", password: "password", password_confirmation: "password", timezone: "UTC" } }
    end
    assert_redirected_to new_pet_path(locale: I18n.default_locale)
    follow_redirect!
    assert_response :success
    assert_equal "Hello, New_user 👋. You've successfully signed up to Cat Feeding Tracker App and this is your first time to sign in, please add your first pet to start tracking. Welcome New_user! " \
                 "We sent a link to new_user@example.com; open it to confirm your address before inviting or sharing.", flash[:notice]
    assert_not User.find_by!(email_address: "new_user@example.com").email_confirmed?, "a typed address starts unconfirmed"
  end

  test "should not create user with invalid params" do
    assert_no_difference("User.count") do
      post registrations_url, params: { user: { username: "", email_address: "new_user@example.com", email_address_confirmation: "new_user@example.com", password: "password", password_confirmation: "password", timezone: "UTC" } }
    end

    assert_response :unprocessable_entity
  end

  test "a failed sign-up shows each error under its own group, once, and not on the next page" do
    post registrations_url, params: { user: { username: "rin", email_address: "rin@example.com", email_address_confirmation: "rim@example.com",
                                              password: "password", password_confirmation: "password", timezone: "UTC" } }
    assert_response :unprocessable_entity
    message = User.new(email_address: "rin@example.com", email_address_confirmation: "rim@example.com").tap(&:validate)
                  .errors.full_messages_for(:email_address_confirmation).first
    assert_select "#sign_up p.text-red-600", text: message, count: 1
    assert_select ".alert-message", count: 0
    assert_equal "rin", css_select("#user_username").first["value"], "what was typed stays"

    get new_registrations_url
    assert_select ".alert-message", count: 0
  end
end
