require "application_system_test_case"

# The edit profile page shows "Current password" only once it's needed.
class ProfileFormTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    sign_in_as @user
    visit edit_users_url(locale: I18n.default_locale)
  end

  test "the current password box opens for a new password, and closes when it's cleared" do
    assert_no_field "user[current_password]"

    fill_in "user[password]", with: "new-password1"
    assert_field "user[current_password]"

    fill_in "user[password]", with: ""
    assert_no_field "user[current_password]"
  end

  test "it opens for a new email, not for the same email in another case" do
    fill_in "user[email_address]", with: @user.email_address.upcase
    assert_no_field "user[current_password]"

    fill_in "user[email_address]", with: "new@example.com"
    assert_field "user[current_password]"

    fill_in "user[current_password]", with: "password123"
    click_on "Save changes"
    assert_current_path users_path(locale: I18n.default_locale)
    assert_equal "new@example.com", @user.reload.email_address
  end

  test "a name change saves without it" do
    fill_in "user[username]", with: "renamed"
    click_on "Save changes"
    assert_current_path users_path(locale: I18n.default_locale)
    assert_equal "renamed", @user.reload.username
  end
end
