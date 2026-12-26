require "application_system_test_case"
require "minitest/mock"

# Choosing the city for the temperatures on the Trackers page: the pop-up suggests and
# searches, the lines appear by themselves once the weather is in, and Undo removes them.
class TemperatureCityTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @pet = pets(:one)
    @today = @pet.household.time_zone.today
    3.times do |ago|
      @pet.trackers.create!(date: @today - ago, feed_time: "08:00", food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, left_amount: 0, total_ate_amount: 50,
                            hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    end
  end

  def chart_roles = page.evaluate_script("document.getElementById('pet-chart').chart.getOption().series.map((series) => series.name)")

  test "choose a city by its Chinese name, see the lines come in, then undo" do
    OpenMeteo.stub(:search, []) do
      sign_in_as users(:one)
      visit pet_trackers_url(@pet, locale: LOCALE)
      assert_selector "turbo-cable-stream-source[connected]", visible: false, wait: 10
      click_on "Choose city"
      assert_selector "#city_results li", count: 6
      fill_in "city_q", with: "桃園"
      assert_selector "#city_results li", count: 1, text: "Taoyuan"
      within("#city_results") { click_on "Choose" }

      assert_selector "#city_notice", text: "Temperatures are for Taoyuan"
      assert_no_selector "dialog[open]"
      assert_not_includes chart_roles, "High (°C)"
    end

    # The worker's part: the weather arrives and the open page shows it by itself.
    city = @pet.household.current_city_choice.city
    days = ->(_, days:) { (0..days).map { |ago| OpenMeteo::Day.new(date: city.today - ago, high: 20 + ago, low: 10) } }
    OpenMeteo.stub(:recent_days, days) { OpenMeteo.stub(:past_days, []) { city.update_temperatures! } }
    Turbo::StreamsChannel.broadcast_refresh_to(@pet.household)
    assert_selector "[data-day-temperature]", text: "20° / 10°", wait: 10
    assert_includes chart_roles, "High (°C)"

    within("#city_notice") { click_on "Undo" }
    assert_selector "#city_invite"
    assert_no_selector "[data-day-temperature]"
    assert_not_includes chart_roles, "High (°C)"
  end

  test "the pop-up closes with ✕ and by a click beside it" do
    sign_in_as users(:one)
    visit household_url(locale: LOCALE)
    click_on "Choose city"
    assert_selector "#city_dialog[open]"
    find("#city_dialog button[aria-label=Close]").click
    assert_no_selector "#city_dialog[open]"
    click_on "Choose city"
    find("#city_dialog[open]").click(x: 0, y: -400)
    assert_no_selector "#city_dialog[open]"
  end
end
