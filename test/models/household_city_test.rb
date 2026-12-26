require "test_helper"

class HouseholdCityTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @household = households(:one)
    @taoyuan, @madrid = [ [ "Taoyuan", 24.99, 121.3, "TW" ], [ "Madrid", 40.4, -3.7, "ES" ] ].map do |name, latitude, longitude, country|
      City.create!(name: name, latitude: latitude, longitude: longitude, country_code: country, time_zone: "Asia/Taipei")
    end
    @today = @household.time_zone.today
    [ @taoyuan, @madrid ].each_with_index do |city, index|
      ((@today - 3)..(@today + 1)).each { |date| city.city_temperatures.create!(date: date, high: 20.4 + index * 10, low: 10, settled: date < @today) }
    end
  end

  def highs = HouseholdTemperatures.new(@household).on(((@today - 2)..@today).to_a).transform_values(&:high)

  test "the first city covers every day; a later one starts today and leaves the days before" do
    assert_equal({}, highs)
    assert_enqueued_with(job: CityTemperaturesJob, args: [ @taoyuan ]) { HouseholdCity.choose!(@household, @taoyuan) }
    assert_equal [ 20, 20, 20 ], highs.values
    HouseholdCity.choose!(@household, @madrid)
    assert_equal({ @today - 2 => 20, @today - 1 => 20, @today => 30 }, highs)
  end

  test "choosing the same city again changes nothing" do
    first = HouseholdCity.choose!(@household, @taoyuan)
    assert_no_difference(-> { HouseholdCity.count }) { assert_equal first, HouseholdCity.choose!(@household, @taoyuan) }
  end

  test "Undo is there for 24 hours, for the last change only" do
    first = HouseholdCity.choose!(@household, @taoyuan)
    assert_predicate first, :undoable?
    second = HouseholdCity.choose!(@household, @madrid)
    assert_not first.undoable?
    assert_equal first, second.previous
    travel 23.hours
    assert_predicate second, :undoable?
    travel 2.hours
    assert_not second.undoable?
  end

  test "today is a forecast, and Fahrenheit is used for a US city or when picked" do
    HouseholdCity.choose!(@household, @taoyuan)
    days = HouseholdTemperatures.new(@household).on([ @today - 1, @today ])
    assert_equal [ false, true ], days.values.map(&:forecast)
    @household.update!(temperature_unit: "F")
    assert_equal 69, highs.values.first
    @household.update!(temperature_unit: nil)
    @taoyuan.update!(country_code: "US")
    assert_predicate Household.find(@household.id), :fahrenheit?
  end

  test "reading many days asks the database no more than reading one" do
    HouseholdCity.choose!(@household, @taoyuan)
    queries = ->(days) { capture_queries { HouseholdTemperatures.new(Household.find(@household.id)).on(((@today - days)..@today).to_a) } }
    assert_equal queries.(0), queries.(3)
  end

  private

  def capture_queries(&block)
    count = 0
    ActiveSupport::Notifications.subscribed(->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }, "sql.active_record", &block)
    count
  end
end
