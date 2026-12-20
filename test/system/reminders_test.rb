require "application_system_test_case"

# The owner sets how often the fountain is cleaned, sees when it's due on Today,
# and turns reminders on; the hourly job then emails it at 9am.
class RemindersTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @household = households(:one)
    @fountain = @household.care_spots.create!(kind: :water_fountain, name: "Kitchen fountain")
  end

  def sign_in(user, lands_on:)
    visit new_session_url(locale: LOCALE)
    find("#email_address").set(user.email_address)
    find("#password").set("password123")
    click_on "Sign in"
    assert_selector "h1", text: lands_on, wait: 10 # the first page after sign-in can be slow when the whole suite runs
  end

  # Waits for a change the page doesn't show.
  def eventually(seconds: 5)
    deadline = Time.now + seconds
    until (result = yield) || Time.now > deadline
      sleep 0.1
    end
    result
  end

  test "the owner sets reminders per job (every … or at set times), sees them on Today and turns reminders on" do
    box = @household.care_spots.create!(kind: :litter_box, name: "Upstairs box", position: -1)
    sign_in(@owner, lands_on: /my cats/i)
    visit household_url(locale: LOCALE)
    click_on "Upstairs box"

    within("##{ActionView::RecordIdentifier.dom_id(box, :routines)}") do
      assert_no_selector "input[aria-label='Set time 1 for scooped']", visible: true # only for "At set times"
      find("select[aria-label='Reminder for scooped']").select("At set times")
      # Chrome's time fields take typing in the browser's 12-hour format, so set them directly.
      execute_script("document.querySelector(\"input[aria-label='Set time 1 for scooped']\").value = '08:00';" \
                     "document.querySelector(\"input[aria-label='Set time 2 for scooped']\").value = '20:00'")
    end
    click_on "Save"
    assert_text "Saved."
    assert_selector "##{ActionView::RecordIdentifier.dom_id(box, :routines)}", text: "🚽 08:00, 20:00"
    assert_equal [ "set_times", %w[08:00 20:00] ], box.care_routines.sole.then { |routine| [ routine.mode, routine.times ] }

    click_on "Kitchen fountain"
    within("##{ActionView::RecordIdentifier.dom_id(@fountain, :routines)}") do
      find("select[aria-label='Reminder for fountain cleaned']").select("Twice a day")
      assert_no_selector "input[aria-label='How many for filter changed']", visible: true # only for "Custom"
      find("select[aria-label='Reminder for filter changed']").select("Custom")
      find("input[aria-label='How many for filter changed']").set("10")
      find("select[aria-label='Hours or days for filter changed']").select("days")
    end
    click_on "Save"
    # "Saved." is still showing from the litter box, so wait for the records themselves.
    routines = { "cleaned" => 12, "filter_changed" => 240 }
    assert eventually { @fountain.care_routines.pluck(:action, :every_hours).to_h == routines }, "fountain reminders saved"

    visit today_url(locale: LOCALE)
    within("##{ActionView::RecordIdentifier.dom_id(@household, :needs_doing)}") do
      # A set time today, due or not done yet, whatever the hour.
      assert_selector "##{ActionView::RecordIdentifier.dom_id(box.care_routines.sole, :due)}", text: "Scooped"
      # 12 hours from now: today or, after noon, tomorrow.
      assert_text(/Fountain cleaned\s+due (tomorrow )?at \d\d:\d\d/)
      assert_no_text "Filter changed", wait: 0 # due in 10 days
    end
    within("##{ActionView::RecordIdentifier.dom_id(@fountain)}") { click_on "💧 Refilled" }
    assert_selector "#care_notice", text: "Kitchen fountain: refilled" # the tap's page refresh is done
    within("##{ActionView::RecordIdentifier.dom_id(@household, :reminders)}") do
      assert_text "Reminders: off"
      click_on "Turn on"
    end
    assert_text "Reminders on for"
    assert_selector "##{ActionView::RecordIdentifier.dom_id(@household, :reminders)}", text: "Reminders by email: on"
    assert @household.reload.owner_reminders_enabled?
  end
end
