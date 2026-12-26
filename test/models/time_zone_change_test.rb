require "test_helper"
require "minitest/mock"

# Moving a household's clock must never change what a saved meal says.
class TimeZoneChangeTest < ActiveSupport::TestCase
  ZONES = %w[Europe/Madrid America/New_York Asia/Tokyo Asia/Kolkata Pacific/Auckland Pacific/Honolulu Etc/UTC].freeze

  setup do
    @owner = users(:one)
    @household = households(:one)
    @pet = @household.pets.first
    @pet.trackers.delete_all
    %w[00:20 08:00 12:27 16:00 23:59].each { |time| meal(time) }
  end

  def meal(time, pet: @pet, date: "2026-06-15")
    Time.use_zone(pet.timezone) do
      pet.trackers.create!(date: date, feed_time: time, food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, left_amount: 0, total_ate_amount: 50,
                           hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
    end
  end

  # The times as the app shows them on the household's clock.
  def clock(pet = @pet)
    zone = User.find(pet.household.owner_id).timezone
    Tracker.where(pet_id: pet.id).order(:id).map { |meal| [ meal.date.iso8601, meal.feed_time.in_time_zone(zone).strftime("%H:%M") ] }
  end

  def city(name, zone, latitude) = City.create!(name: name, latitude: latitude, longitude: 1, country_code: "XX", time_zone: zone)
  def switch(zone, **) = TimeZoneChange.switch!(@household.reload, zone, **)

  test "every saved meal keeps its date and time, there and back, in any time zone" do
    before = clock
    stored = Tracker.where(pet_id: @pet.id).order(:id).pluck(:feed_time)
    ZONES.each do |zone|
      change = switch(zone)
      assert_equal zone, @owner.reload.timezone
      assert_equal before, clock, zone
      change.undo!
      assert_equal "Asia/Taipei", @owner.reload.timezone
      assert_equal before, clock, "#{zone} and back"
    end
    assert_equal stored, Tracker.where(pet_id: @pet.id).order(:id).pluck(:feed_time), "exactly what was stored before"
  end

  test "the order of a day's meals stays the same" do
    order = -> { @pet.trackers.newest_first(User.find(@owner.id).timezone).pluck(:id) }
    before = order.call
    switch("America/New_York")
    assert_equal before, order.call
  end

  test "a meal added after the switch keeps its time when the switch is undone" do
    change = switch("Europe/Madrid")
    meal("09:15", pet: Pet.find(@pet.id))
    change.undo!
    assert_equal "09:15", clock.last.last
  end

  test "another household's meals and a meal without a time are left alone" do
    other = pets(:two)
    meal("08:00", pet: other)
    before = clock(other)
    untimed = meal("10:00").tap { |tracker| tracker.update_columns(feed_time: nil) }
    switch("Europe/Madrid")
    assert_equal before, clock(other)
    assert_nil untimed.reload.feed_time
  end

  test "an unknown or the same time zone changes nothing" do
    [ "Mars/Base", "", nil, "Asia/Taipei", { "a" => "b" } ].each { |zone| assert_nil switch(zone), zone.inspect }
    assert_equal 0, TimeZoneChange.count
    assert_equal "Asia/Taipei", @owner.reload.timezone
  end

  test "a trip takes the temperatures along from today, and one Undo brings both back" do
    taoyuan, madrid, barcelona = city("Taoyuan", "Asia/Taipei", 24), city("Madrid", "Europe/Madrid", 40), city("Barcelona", "Europe/Madrid", 41)
    HouseholdCity.choose!(@household, taoyuan)
    change = switch("Europe/Madrid", city: madrid)
    choice = @household.reload.current_city_choice
    assert_equal madrid, choice.city
    assert_equal ActiveSupport::TimeZone["Europe/Madrid"].today, choice.starts_on
    assert_equal "Taoyuan", choice.previous.city.name

    HouseholdCity.choose!(@household, barcelona)
    assert_equal "Taoyuan", @household.current_city_choice.previous.city.name, "Madrid was never used for a day"
    change.undo!
    assert_equal taoyuan, @household.reload.current_city_choice.city
    assert_equal 0, TimeZoneChange.count
  end

  test "a household without a city gets no temperatures from a trip" do
    change = switch("Europe/Madrid", city: city("Madrid", "Europe/Madrid", 40))
    assert_nil @household.current_city_choice
    assert_nil change.household_city
  end

  test "Undo lasts 24 hours and only for the last change" do
    first = switch("Europe/Madrid")
    second = switch("Asia/Tokyo")
    assert_not first.undoable?
    first.undo!
    assert_equal "Asia/Tokyo", @owner.reload.timezone
    travel 25.hours
    second.undo!
    assert_equal "Asia/Tokyo", @owner.reload.timezone
  end

  test "reminders keep their language on a trip" do
    assert_equal :"zh-TW", @owner.message_language
    switch("Europe/Madrid")
    assert_equal :"zh-TW", @owner.reload.message_language
  end

  test "going home offers the city used there, not the time zone's biggest" do
    taoyuan = city("Taoyuan", "Asia/Taipei", 24)
    HouseholdCity.choose!(@household, taoyuan)
    trip = Trip.new(@household, "Europe/Madrid")
    assert_equal [ true, true, "Madrid" ], [ trip.away?, trip.changes_temperature?, trip.place ]
    switch("Europe/Madrid", city: City.from_token(trip.city.token))
    assert_equal taoyuan, Trip.new(@household.reload, "Asia/Taipei").city
  end

  test "nothing to ask on the same clock, for an unknown zone, or where no city is known" do
    assert_not Trip.new(@household, "Asia/Manila").away?
    assert_not Trip.new(@household, "Nowhere").away?
    assert_not Trip.new(@household, nil).away?
    OpenMeteo.stub(:search, []) do
      trip = Trip.new(@household, "America/Argentina/Ushuaia")
      assert_equal [ true, nil, "Ushuaia" ], [ trip.away?, trip.city, trip.place ]
    end
  end
end
