require "application_system_test_case"

# Sign-up ticks the password rules while they're typed, so a mistake shows before the form is sent.
class SignUpFormTest < ApplicationSystemTestCase
  test "the checklist ticks the length and the match as the passwords are typed" do
    visit new_registrations_url(locale: I18n.default_locale)
    length = "#password_checklist li[data-password-checklist-target='length']"
    match = "#password_checklist li[data-password-checklist-target='match']"
    assert_selector "#{length}[data-met='false']"
    assert_selector "#{match}[data-met='false']"

    fill_in "user_password", with: "short"
    assert_selector "#{length}[data-met='false']"
    fill_in "user_password", with: "long-enough"
    assert_selector "#{length}[data-met='true']"

    fill_in "user_password_confirmation", with: "long-enoug"
    assert_selector "#{match}[data-met='false']"
    fill_in "user_password_confirmation", with: "long-enough"
    assert_selector "#{match}[data-met='true']"

    click_on I18n.t("sessions.new.show_password")
    assert_equal "text", find("#user_password")[:type]
  end
end
