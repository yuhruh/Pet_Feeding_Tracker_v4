require "application_system_test_case"

# The owner's device in Madrid while the household is on Taipei time.
class TripTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    @pet.trackers.delete_all
    Time.use_zone("Asia/Taipei") do
      @pet.trackers.create!(date: Date.new(2026, 6, 15), feed_time: "08:10", food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, left_amount: 0, total_ate_amount: 50,
                            hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    end
  end

  teardown { device_in("") }

  def device_in(zone) = page.driver.browser.execute_cdp("Emulation.setTimezoneOverride", timezoneId: zone)
  def open_trackers = visit(pet_trackers_url(@pet, locale: LOCALE))

  test "Yes switches the clock, the meal still says 08:10, and Undo goes back" do
    sign_in_as @owner
    device_in("Europe/Madrid")
    open_trackers
    within("#trip_dialog[open]") do
      assert_text "Is Aji in Madrid too?"
      assert_equal "trip_dialog_title", page.evaluate_script("document.activeElement.id"), "Enter by itself doesn't answer Yes"
      click_on "Yes, switch to Madrid"
    end
    within("#setting_changed[open]") { click_on "OK" }
    assert_selector "#setting_notice", text: "Time zone changed from Taipei to Madrid."
    assert_no_selector "dialog[open]"
    assert_equal "Europe/Madrid", @owner.reload.timezone
    assert_selector "#meals_2026-06-15", text: "08:10"
    open_trackers
    assert_selector "#setting_notice"
    assert_no_selector "dialog[open]", wait: 1

    click_on "Undo"
    assert_selector "#setting_notice", text: "Back to Taipei time."
    assert_equal "Asia/Taipei", @owner.reload.timezone
    assert_selector "#meals_2026-06-15", text: "08:10"
  end

  test "No is remembered on this device until it's home again" do
    sign_in_as @owner
    device_in("Europe/Madrid")
    open_trackers
    within("#trip_dialog[open]") { click_on "No, keep Taipei" }
    assert_selector "#trip_kept", text: "Still using Taipei time"
    open_trackers
    assert_no_selector "#trip_dialog[open]", wait: 1

    device_in("Asia/Taipei")
    open_trackers
    assert_no_selector "#trip_dialog[open]", wait: 1
    device_in("Europe/Madrid")
    open_trackers
    assert_selector "#trip_dialog[open]", text: "Is Aji in Madrid too?"
  end

  test "My household changes the time zone by hand, after asking when it isn't this device's" do
    sign_in_as @owner
    device_in("Asia/Taipei")
    visit household_url(locale: LOCALE)
    find("#change_time_zone").click
    within("#time_zone_dialog[open]") do
      find("option[value='Asia/Tokyo']").select_option
      click_on "Save"
      assert_text "Change to Tokyo time?"
      click_on "Change time zone"
    end
    within("#setting_changed[open]") { click_on "OK" }
    assert_selector "#household_time_zone", text: "Tokyo"
    assert_equal "Asia/Tokyo", @owner.reload.timezone
  end
end
