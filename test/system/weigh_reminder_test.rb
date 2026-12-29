require "application_system_test_case"

class WeighReminderTest < ApplicationSystemTestCase
  test "tapping tiles, Custom and the switch saves" do
    pet = pets(:one)
    sign_in_as(users(:one))
    visit pet_url(pet, locale: :en)

    find("label", text: "Weekly", exact_text: true).click
    assert_eventually { pet.reload.weigh_every_days == 7 }

    assert_no_selector "#weigh_every_days"
    find("label", text: "Custom", exact_text: true).click
    fill_in "weigh_every_days", with: "20"
    find("input[type=submit][value=Save]").click
    assert_eventually { pet.reload.weigh_every_days == 20 }
    assert_selector "#weigh_every_days"

    find("label:has(#weigh_reminder_enabled)").click
    assert_text "No reminders"
    assert_no_text "Monthly"
    find("label:has(#weigh_reminder_enabled)").click
    assert_text "Monthly"
    assert_equal [ true, 20 ], [ pet.reload.weigh_reminders, pet.weigh_every_days ]
  end

  private

  def assert_eventually
    30.times { yield ? (return assert(true)) : sleep(0.1) }
    flunk "it never happened"
  end
end
