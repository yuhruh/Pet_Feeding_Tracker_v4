require "test_helper"

class HouseholdTimeZonesControllerTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    @household = @pet.household
    taoyuan = City.known.find { |city| city["key"] == "taoyuan" }
    HouseholdCity.choose!(@household, City.from_token(City.build_known(taoyuan).token))
    @pet.trackers.delete_all
    Time.use_zone("Asia/Taipei") do
      @pet.trackers.create!(date: @household.time_zone.today, feed_time: "08:10", food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, left_amount: 0, total_ate_amount: 50,
                            hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    end
  end

  def caregiver(zone)
    User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com", password: "password123", timezone: zone)
        .tap { |user| @household.memberships.create!(user: user, role: :caregiver) }
  end

  test "asks with both clocks and names the place" do
    log_in_as(@owner)
    travel_to Time.utc(2026, 12, 26, 9, 30) do
      get household_time_zone_path(zone: "Europe/Madrid", pet_id: @pet.id, **L)
    end
    assert_select "[data-trip-question] h2", text: /Is Aji in Madrid too\?/
    assert_select "p", text: /Madrid time \(10:30\)\. Aji Tracker is set to Taoyuan \(17:30\)\.\s+Switching changes the time and the temperature/
    assert_select "button", text: "No, keep Taoyuan"
  end

  test "asks nothing on the same clock or for a made-up zone" do
    log_in_as(@owner)
    [ "Asia/Taipei", "Asia/Manila", "<script>", "" ].each do |zone|
      get household_time_zone_path(zone: zone, **L)
      assert_response :success
      assert_select "[data-trip-question]", count: 0
    end
  end

  test "Yes moves the clock and the city, the meals read the same, and Undo takes it all back" do
    log_in_as(@owner)
    patch household_time_zone_path(**L), params: { zone: "Europe/Madrid", trip: 1 }
    assert_equal [ "Europe/Madrid", "madrid" ], [ @owner.reload.timezone, @household.reload.current_city_choice.city.key ]
    get pet_trackers_url(@pet, **L)
    assert_select "#setting_notice[data-kind=both]", text: /City and time zone changed from Taoyuan to Madrid\..*Saved meals keep their times/m
    assert_select "#meal_list", text: /08:10/
    get household_url(**L)
    assert_select "#household_time_zone", text: /Madrid · Europe\/Madrid/
    assert_select "#household_temperature [data-undo]", count: 0, message: "the message has it"

    delete household_time_zone_path(id: @household.last_time_zone_change.id, **L)
    assert_equal [ "Asia/Taipei", "taoyuan" ], [ @owner.reload.timezone, @household.reload.current_city_choice.city.key ]
    get pet_trackers_url(@pet, **L)
    assert_select "#meal_list", text: /08:10/
    assert_select "#setting_notice[data-kind=undone]", text: /Back to Taoyuan and Taipei time/
  end

  test "from My household only the time changes" do
    log_in_as(@owner)
    patch household_time_zone_path(**L), params: { zone: "Europe/Madrid" }
    assert_equal [ "Europe/Madrid", "taoyuan" ], [ @owner.reload.timezone, @household.reload.current_city_choice.city.key ]
    get pet_trackers_url(@pet, **L)
    assert_select "#setting_notice[data-kind=time_zone]", text: /Time zone changed from Taipei to Madrid\..*still for Taoyuan/m
    patch hide_notice_household_time_zone_path(id: @household.last_time_zone_change.id, **L)
    get pet_trackers_url(@pet, **L)
    assert_select "#setting_notice", count: 0
  end

  test "a caregiver in another time zone sees the times that were typed, before and after a switch" do
    mom = caregiver("America/New_York")
    log_in_as(mom)
    get pet_trackers_url(@pet, **L)
    assert_select "#meal_list", text: /08:10/
    assert_select "#trip_dialog", count: 0, message: "only the owner is asked"
    TimeZoneChange.switch!(@household, "Europe/Madrid")
    get pet_trackers_url(@pet, **L)
    assert_select "#meal_list", text: /08:10/
  end

  test "nobody else can switch it or undo it" do
    change = TimeZoneChange.switch!(@household, "Europe/Madrid")
    log_in_as(caregiver("Asia/Taipei"))
    patch household_time_zone_path(**L), params: { zone: "Asia/Tokyo" }
    delete household_time_zone_path(id: change.id, **L)
    delete session_path(**L)
    log_in_as(users(:two))
    delete household_time_zone_path(id: change.id, **L)
    patch hide_notice_household_time_zone_path(id: change.id, **L)
    assert_equal "Europe/Madrid", @owner.reload.timezone
    assert_not change.reload.notice_hidden?
  end

  test "a city picked in the pop-up can take the time zone along, also as the first city" do
    HouseholdCity.delete_all
    log_in_as(@owner)
    barcelona = City.build_known(City.known.find { |city| city["key"] == "barcelona" })
    patch household_time_zone_path(**L), params: { zone: "Europe/Madrid", city: barcelona.token }
    assert_equal [ "Europe/Madrid", "barcelona" ], [ @owner.reload.timezone, @household.reload.current_city_choice.city.key ]
    follow_redirect!
    assert_select "dialog#setting_changed h2", text: "City and time zone changed"
  end

  test "asks before a time zone that isn't the device's" do
    log_in_as(@owner)
    get confirm_household_time_zone_path(zone: "Europe/Madrid", device: "Asia/Taipei", **L)
    assert_select "turbo-frame#time_zone_question h2", text: /Change to Madrid time\?/
    assert_select "button", text: "Cancel, keep Taipei time"
    get confirm_household_time_zone_path(zone: "nope", device: "Asia/Taipei", **L)
    assert_response :not_found
  end
end
