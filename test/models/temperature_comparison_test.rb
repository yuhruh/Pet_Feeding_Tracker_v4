require "test_helper"

class TemperatureComparisonTest < ActiveSupport::TestCase
  setup do
    @pet = pets(:one)
    @household = @pet.household
    @pet.trackers.delete_all
    @city = City.create!(name: "Taoyuan", latitude: 24.99, longitude: 121.3, country_code: "TW", time_zone: "Asia/Taipei")
    HouseholdCity.choose!(@household, @city)
    @today = @household.time_zone.today
  end

  # Days back from yesterday, one per high; wet and dry grams eaten each day.
  def days(*highs, wet: ->(high) { high }, dry: 30)
    highs.each_with_index { |high, index| day(@today - 1 - index, high, wet: wet.call(high), dry: dry) }
  end

  def day(date, high, wet: 100, dry: 30, note: nil, settled: true)
    @city.city_temperatures.create!(date: date, high: high, low: high - 8, settled: settled)
    { "Wet" => wet, "Kibble" => dry }.each do |type, grams|
      next unless grams
      @pet.trackers.create!(date: date, feed_time: "08:00", food_type: type, brand: "ciao", description: "tuna", amount: 300, left_amount: 300 - grams, total_ate_amount: grams,
                            hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x", note: note)
    end
  end

  def compare(**ranges) = TemperatureComparison.new(@pet, **ranges)

  test "starts with about the coolest and the hottest fifth of the days" do
    days(*(11..30))
    comparison = compare
    assert_predicate comparison, :ready?
    assert_equal [ 11..14, 27..30 ], [ comparison.cooler.range, comparison.warmer.range ]
    assert_equal [ 4, 13, 30, 43 ], [ comparison.cooler.count, comparison.cooler.average(:wet), comparison.cooler.average(:dry), comparison.cooler.total ]
    assert_equal 29, comparison.warmer.average(:wet)
    assert_not comparison.changed?
  end

  test "one side changes without touching the other" do
    days(*(11..30))
    comparison = compare(warmer: "20..22")
    assert_equal [ 11..14, 20..22 ], [ comparison.cooler.range, comparison.warmer.range ]
    assert_equal 21, comparison.warmer.average(:wet)
    assert_predicate comparison, :changed?
  end

  test "ranges that overlap or make no sense fall back to the starting ones" do
    days(*(11..30))
    [ { cooler: "11..28" }, { cooler: "25..26", warmer: "20..21" }, { cooler: "20..12" }, { warmer: "hot" }, { cooler: { "a" => "b" } } ].each do |ranges|
      assert_not compare(**ranges).changed?, ranges.inspect
    end
  end

  test "leaves out today, hotel days, days without a temperature and unfinished meals" do
    days(*(11..30))
    day(@today, 40, settled: false)
    day(@today - 40, 41, note: "at the cat hotel")
    day(@today - 41, 42, wet: nil, dry: nil)
    @pet.trackers.create!(date: @today - 60, feed_time: "08:00", food_type: "Wet", brand: "ciao", description: "tuna", amount: 50, total_ate_amount: 50)
    assert_equal 20, compare.days.size
    assert_equal 11..30, compare.bounds
  end

  test "isn't shown with few days or one temperature" do
    days(*(11..25))
    assert_not compare.ready?
    @pet.trackers.delete_all
    CityTemperature.delete_all
    days(*Array.new(25, 20))
    assert_not compare.ready?
    assert_not TemperatureComparison.new(pets(:two)).ready?
  end

  test "the trend has five ranges up to where the hottest days are, and every day is in one" do
    days(*(8..37).to_a)
    bands = compare.bands
    assert_equal [ 8..19, 20..24, 25..29, 30..34, 35..37 ], bands.map(&:range)
    assert_equal 30, bands.sum(&:count)
  end

  test "works below zero and in Fahrenheit" do
    days(*(-15..14))
    comparison = compare(cooler: "-15..-10")
    assert_equal(-15..-10, comparison.cooler.range)
    assert_equal 30, comparison.bands.sum(&:count)
    @household.update!(temperature_unit: "F")
    fahrenheit = TemperatureComparison.new(@pet.reload)
    assert_equal 5..57, fahrenheit.bounds
    assert_equal 30, fahrenheit.bands.sum(&:count)
  end
end
