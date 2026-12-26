require "application_system_test_case"

# The temperature card with a real slider: the handles stop at the other side's range, the
# button counts the days, only the changed side changes, and "See meals" goes to the list.
class TemperatureCardSystemTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @pet = pets(:one)
    @pet.trackers.delete_all
    city = City.create!(name: "Taoyuan", latitude: 24.99, longitude: 121.3, country_code: "TW", time_zone: "Asia/Taipei")
    HouseholdCity.choose!(@pet.household, city)
    today = @pet.household.time_zone.today
    (11..30).each_with_index do |high, index|
      city.city_temperatures.create!(date: today - 1 - index, high: high, low: 5, settled: true)
      @pet.trackers.create!(date: today - 1 - index, feed_time: "08:00", food_type: "Wet", brand: "ciao", description: "tuna", amount: high * 4, left_amount: 0, total_ate_amount: high * 4,
                            hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    end
  end

  test "change one side with the slider, then see its meals" do
    sign_in_as users(:one)
    visit pet_trackers_url(@pet, locale: LOCALE)
    within("#cooler_days") { assert_text "Up to 14°" }
    find("#warmer_days button").click

    within("#warmer_dialog") do
      low, high = all("input[type=range]").to_a
      20.times { low.send_keys(:left) }
      assert_button "Use 15–30° · 16 days" # stops where the cooler side ends
      5.times { low.send_keys(:right) }
      8.times { high.send_keys(:left) }
      click_button "Use 20–22° · 3 days"
    end
    assert_no_selector "dialog[open]"
    within("#warmer_days") { assert_text "20–22°" }
    within("#cooler_days") { assert_text "Up to 14°" }
    assert_selector "#compare_wet", text: "84 g"

    within("#warmer_days") { click_on "See meals" }
    assert_selector "#temperature_filter", text: "20–22°"
    assert_selector "[data-day-temperature]", count: 3
    find("#temperature_filter").click
    assert_no_selector "#temperature_filter"
    within("#warmer_days") { assert_text "20–22°" }
  end

  test "How is this worked out? opens and closes" do
    sign_in_as users(:one)
    visit pet_trackers_url(@pet, locale: LOCALE)
    click_on "How is this worked out?"
    within("#how_dialog") do
      assert_text "Wet 200 g ÷ 4 days"
      find("button[aria-label=Close]").click
    end
    assert_no_selector "#how_dialog[open]"
  end
end
