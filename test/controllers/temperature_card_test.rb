require "test_helper"

# The card on the Trackers page that compares cooler and warmer days, and the list of only those days.
class TemperatureCardTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @household = @pet.household
    @pet.trackers.delete_all
    city = City.create!(name: "Taoyuan", latitude: 24.99, longitude: 121.3, country_code: "TW", time_zone: "Asia/Taipei")
    HouseholdCity.choose!(@household, city)
    @today = @household.time_zone.today
    (11..30).each_with_index do |high, index| # 11° yesterday, 30° twenty days ago
      date = @today - 1 - index
      city.city_temperatures.create!(date: date, high: high, low: 5, settled: true)
      meal(date, "Wet", high * 4)
      meal(date, "Kibble", 30)
    end
  end

  def meal(date, type, grams)
    @pet.trackers.create!(date: date, feed_time: "08:00", food_type: type, brand: "ciao", description: "tuna", amount: grams, left_amount: 0, total_ate_amount: grams,
                          hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
  end

  test "shows wet and dry on both sides, the change, the trend and how it's worked out" do
    log_in_as(@owner)
    get pet_trackers_url(@pet, **L)
    assert_select "#temperature_card h2", text: /Does temperature change how much/
    assert_select "#cooler_days", text: /Up to 14°.*4 days/m
    assert_select "#warmer_days", text: /27° and over.*4 days/m
    assert_select "#compare_wet", text: /\+64 g.*50 g.*114 g/m
    assert_select "#compare_dry", text: /about the same.*30 g.*30 g/m
    assert_select "#temperature_card", text: /80 g → 144 g/
    assert_select "#temperature_trend [data-trend=wet] li", count: 5
    assert_select "#temperature_card", text: /only a few days/
    assert_select "#how_dialog", text: /Wet 200 g ÷ 4 days\s+50 g a day/
  end

  test "See meals lists only those days, together with the other filters, and can be cleared" do
    log_in_as(@owner)
    get pet_trackers_url(@pet, temperature: "11..12", **L)
    assert_select "#temperature_filter", text: /Up to 12°/
    assert_select "[id^=meals_20]", count: 2
    assert_select "#temperature_card #cooler_days", text: /4 days/, message: "the card still compares every day"
    get pet_trackers_url(@pet, temperature: "11..12", food_type: "wet", **L)
    assert_select "[id^=tracker_]", minimum: 1
    assert_select "#temperature_filter[href=?]", pet_trackers_path(@pet, food_type: "wet", **L)
    assert_select "[id^=meals_20] .relative.flex", count: 2
    get pet_trackers_url(@pet, temperature: "nonsense", **L)
    assert_select "#temperature_filter", count: 0
  end

  test "the CSV export follows the temperature filter" do
    log_in_as(@owner)
    get pet_trackers_url(@pet, temperature: "11..12", format: :csv, **L)
    assert_equal 5, response.body.lines.size, "a heading and two meals on each of two days"
    assert_match "filtered", response.headers["Content-Disposition"]
  end

  test "a chosen range stays while searching, and can go back to the start" do
    log_in_as(@owner)
    get pet_trackers_url(@pet, warmer: "20..22", **L)
    assert_select "#warmer_days", text: /20–22°/
    assert_select "#tracker_search input[name=warmer][value=?]", "20..22"
    assert_select "#temperature_card a", text: "Back to the starting ranges"
  end

  test "no card without a city, and none for a viewer, whose filter is ignored" do
    viewer = User.create!(username: "gran", email_address: "gran@example.com", email_address_confirmation: "gran@example.com", password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: viewer, role: :viewer)
    log_in_as(viewer)
    get pet_trackers_url(@pet, temperature: "11..12", **L)
    assert_response :success
    assert_select "#temperature_card, #temperature_filter", count: 0
    assert_match(/temp_high/, response.body)
    delete session_path(**L)

    HouseholdCity.delete_all
    log_in_as(@owner)
    get pet_trackers_url(@pet, temperature: "11..12", **L)
    assert_select "#temperature_card, #temperature_filter", count: 0
    assert_select "[id^=meals_20]", minimum: 5
  end
end
