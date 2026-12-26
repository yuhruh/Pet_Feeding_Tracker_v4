require "test_helper"
require "minitest/mock"

# The city for temperature: the owner chooses it on the Trackers page or in My household,
# can undo for a day, and sees the high and low of each day. Nobody else can change it.
class HouseholdCitiesControllerTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @household = @pet.household
    @today = @household.time_zone.today
    @pet.trackers.create!(date: @today, feed_time: "08:00", food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, left_amount: 0, total_ate_amount: 50,
                          hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    @taoyuan = City.build_known(City.known.find { |city| city["key"] == "taoyuan" })
  end

  def member(role)
    User.create!(username: role.to_s, email_address: "#{role}@example.com", email_address_confirmation: "#{role}@example.com", password: "password123",
                 timezone: "Asia/Taipei").tap { |user| @household.memberships.create!(user: user, role: role) }
  end

  def choose(city = @taoyuan) = patch(household_city_path(**L), params: { city: city.token })

  def with_temperatures
    HouseholdCity.choose!(@household, City.from_token(@taoyuan.token)).tap do |choice|
      choice.city.city_temperatures.create!(date: @today, high: 12.4, low: 9.4)
    end
  end

  def chart_series
    JSON.parse(css_select("#pet-chart").first["data-echart-options-value"])["series"]
  end

  test "without a city the chart is unchanged but for one line, which can be hidden for good" do
    log_in_as(@owner)
    get pet_trackers_url(@pet, **L)
    assert_select "#city_invite", text: /high and low temperature/
    assert_select "dialog#city_dialog turbo-frame#city_results"
    assert_empty chart_series.select { |series| series["role"].start_with?("temp") }
    patch household_temperature_path(**L), params: { temperature_invite_hidden: true }
    get pet_trackers_url(@pet, **L)
    assert_select "#city_invite", count: 0
  end

  test "the list suggests, searches, and says when the search is down" do
    log_in_as(@owner)
    get household_city_path(**L)
    assert_select "turbo-frame#city_results li", count: 6, text: /Choose/
    OpenMeteo.stub(:search, ->(*) { raise OpenMeteo::Error }) { get household_city_path(q: "Lisbon", **L) }
    assert_select "[role=status]", text: /isn't answering/
    OpenMeteo.stub(:search, []) { get household_city_path(q: "zzzz", **L) }
    assert_select "p", text: /No city found/
  end

  test "choosing a city shows its temperatures, and Undo takes it back" do
    log_in_as(@owner)
    assert_difference(-> { @household.household_cities.count }) { choose }
    choice = @household.current_city_choice
    choice.city.city_temperatures.create!(date: @today, high: 12.4, low: 9.4)

    get pet_trackers_url(@pet, **L)
    assert_select "#city_invite", count: 0
    assert_select "#city_pin", text: /Taoyuan/
    assert_select "#setting_notice[data-kind=city]", text: /Temperatures are for Taoyuan/
    assert_select "[data-day-temperature]", text: /12° \/ 9°\s+forecast/
    assert_equal [ 12, 9 ], chart_series.select { |series| series["role"].start_with?("temp") }.map { |series| series["data"].last }

    delete household_city_path(id: choice.id, **L)
    assert_nil @household.current_city_choice
    get pet_trackers_url(@pet, **L)
    assert_select "#city_invite"
  end

  test "closing the message keeps Undo in My household until the day is over" do
    choice = with_temperatures
    log_in_as(@owner)
    patch hide_notice_household_city_path(id: choice.id, **L)
    get pet_trackers_url(@pet, **L)
    assert_select "#setting_notice", count: 0
    get household_url(**L)
    assert_select "#household_temperature form[action=?] button", household_city_path(id: choice.id, **L), count: 0
    assert_select "#household_temperature button", text: "Undo"

    choice.update_columns(created_at: 25.hours.ago)
    get household_url(**L)
    assert_select "#household_temperature button", text: "Undo", count: 0
    assert_no_difference(-> { HouseholdCity.count }) { delete household_city_path(id: choice.id, **L) }
  end

  test "a made-up city is refused" do
    log_in_as(@owner)
    assert_no_difference(-> { City.count }) { patch household_city_path(**L), params: { city: "junk" } }
    follow_redirect!
    assert_match "couldn&#39;t be saved", response.body
  end

  test "°F changes the numbers" do
    with_temperatures
    log_in_as(@owner)
    patch household_temperature_path(**L), params: { temperature_unit: "F" }
    get pet_trackers_url(@pet, **L)
    assert_select "[data-day-temperature]", text: /54° \/ 49°/
    patch household_temperature_path(**L), params: { temperature_unit: "K" }
    assert_equal "F", @household.reload.temperature_unit
  end

  test "a caregiver sees the temperatures and the city, but can't change it" do
    with_temperatures
    log_in_as(member(:caregiver))
    get pet_trackers_url(@pet, **L)
    assert_select "span#city_pin", text: /Taoyuan/
    assert_select "[data-day-temperature]"
    assert_select "#setting_notice, #setting_changed, #city_dialog", count: 0
    assert_no_difference(-> { HouseholdCity.count }) do
      choose
      delete household_city_path(id: @household.current_city_choice.id, **L)
    end
    assert_nil users(:two).owned_household.current_city_choice
  end

  test "a viewer sees no city name, and a shared link has no temperatures at all" do
    with_temperatures
    log_in_as(member(:viewer))
    get pet_trackers_url(@pet, **L)
    assert_select "#city_pin", count: 0
    assert_no_match "Taoyuan", response.body
    delete session_path(**L)

    @pet.update!(share_token: "abc123", share_expires_at: nil)
    get shared_pet_trackers_url(share_token: "abc123", **L)
    assert_response :success
    assert_no_match(/temp_high|Taoyuan/, response.body)
  end

  test "another household's owner can't undo or change this one's city" do
    choice = with_temperatures
    log_in_as(users(:two))
    delete household_city_path(id: choice.id, **L)
    patch hide_notice_household_city_path(id: choice.id, **L)
    choose
    assert_equal choice, @household.current_city_choice
    assert_not choice.reload.notice_hidden?
  end

  test "signed out, it asks to sign in" do
    get household_city_path(**L)
    assert_response :redirect
  end

  test "after a change: the pop-up once, then the message on both pages, then only under the setting" do
    with_temperatures
    log_in_as(@owner)
    choose(City.build_known(City.known.find { |city| city["key"] == "taichung" }))
    follow_redirect!
    assert_select "dialog#setting_changed h2", text: "City changed"
    assert_select "dialog#setting_changed", text: /Taoyuan → Taichung.*Earlier days keep Taoyuan/m
    assert_select "#setting_notice", text: /City changed from Taoyuan to Taichung.*Undo until tomorrow/m
    assert_select "[data-undo=city]", count: 1, message: "only in the city pop-up while the message shows"

    get household_url(**L)
    assert_select "dialog#setting_changed", count: 0
    get pet_trackers_url(@pet, **L)
    assert_select "#setting_notice", text: /City changed/

    patch hide_notice_household_city_path(id: @household.current_city_choice.id, **L)
    get household_url(**L)
    assert_select "#setting_notice", count: 0
    assert_select "#household_temperature [data-undo=city]", text: /Changed from Taoyuan/
    delete household_city_path(id: @household.current_city_choice.id, **L)
    follow_redirect!
    assert_select "#setting_notice[data-kind=undone]", text: /Back to Taoyuan\./
  end

  test "closing the newest message doesn't bring up an older one" do
    with_temperatures
    TimeZoneChange.switch!(@household, "Europe/Madrid")
    log_in_as(@owner)
    patch hide_notice_household_time_zone_path(id: @household.last_time_zone_change.id, **L)
    get household_url(**L)
    assert_select "#setting_notice", count: 0
    assert_select "#household_temperature [data-undo]", count: 2
  end

  test "going back to the old city within a day is an Undo; later it's a new change" do
    first = with_temperatures
    taichung = City.build_known(City.known.find { |city| city["key"] == "taichung" })
    log_in_as(@owner)
    choose(taichung)
    choose
    assert_equal [ first.id ], @household.household_cities.pluck(:id)
    choose(taichung)
    travel 25.hours
    log_in_as(@owner)
    choose
    assert_equal %w[taoyuan taichung taoyuan], @household.household_cities.order(:id).map { |choice| choice.city.key }
  end

  test "a unit change says so, with Undo, and the same unit says nothing" do
    log_in_as(@owner)
    patch household_temperature_path(**L), params: { temperature_unit: "F" }
    follow_redirect!
    assert_select "#setting_notice[data-kind=unit]", text: /Temperature unit changed from °C to °F\./
    assert_select "#setting_notice input[name=temperature_unit][value=C]"
    get household_url(**L)
    assert_select "#setting_notice", count: 0
    patch household_temperature_path(**L), params: { temperature_unit: "F" }
    follow_redirect!
    assert_select "#setting_notice", count: 0
  end

  test "the question shows both clocks, and offers the time zone too" do
    with_temperatures
    log_in_as(@owner)
    madrid = City.build_known(City.known.find { |city| city["key"] == "madrid" })
    travel_to Time.utc(2026, 12, 26, 15, 10) do
      get confirm_household_city_path(city: madrid.token, device: "Asia/Taipei", **L)
      assert_select "turbo-frame#city_question h2", text: /Change city to Madrid\?/
      assert_select "[data-setting-question]", text: /Taipei · 23:10.*Madrid.*16:10.*7 h behind/m
      assert_equal [ "Change city only", "Change city and time zone", "Cancel, keep Taoyuan" ], css_select("[data-setting-question] button").map { |button| button.text.squish }
      get confirm_household_city_path(city: madrid.token, device: "Europe/Madrid", **L)
      assert_equal "Change city and time zone", css_select("[data-setting-question] button").first.text
      get confirm_household_city_path(city: "junk", device: "Asia/Taipei", **L)
      assert_response :not_found
    end
  end
end
