require "test_helper"
require "minitest/mock"

class CityTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @household = households(:one)
    @household.pets.each { |pet| pet.trackers.delete_all }
    @city = City.from_token(City.build_known(City.known.find { |city| city["key"] == "taoyuan" }).token)
    @today = @city.today
  end

  def meal_on(date)
    @household.pets.first.trackers.create!(date: date, feed_time: "08:00", food_type: "Wet", brand: "B", description: "Tuna", amount: 50, left_amount: 0,
                                           hungry: "eat_right_away", love: "Yes", come_back_to_eat: "-", frequency: 1, result: "x")
  end

  def day(date, high = 20, low = 10) = OpenMeteo::Day.new(date: date, high: high, low: low)

  # Runs the update with the service answering each date it's asked for; returns the dates asked.
  def update(high: 20)
    asked = { recent: [], past: [] }
    recent = ->(_, days:) { ((@today - days)..@today).to_a.tap { |dates| asked[:recent] += dates }.map { |date| day(date, high) } }
    past = ->(_, dates) { dates.to_a.tap { |list| asked[:past] += list }.map { |date| day(date, high) } }
    changed = OpenMeteo.stub(:recent_days, recent) { OpenMeteo.stub(:past_days, past) { @city.update_temperatures! } }
    [ changed, asked ]
  end

  test "a signed token brings the city back, and a changed one doesn't" do
    assert_equal "taoyuan", @city.key
    assert_equal @city, City.from_token(@city.token), "the same place is one record"
    assert_nil City.from_token(@city.token.sub(/.{4}\z/, "0000"))
    assert_nil City.from_token(nil)
  end

  test "shows its name in the page's language" do
    assert_equal "Taoyuan", @city.display_name
    I18n.with_locale(:"zh-TW") { assert_equal "桃園", @city.display_name }
    assert_equal "Taiwan", @city.place
  end

  test "fills in every day since the first meal, and today as a forecast" do
    meal_on(@today - 40)
    HouseholdCity.choose!(@household, @city)
    changed, = update
    assert changed
    assert_equal 41, @city.city_temperatures.count
    assert_equal [ @today ], @city.city_temperatures.where(settled: false).pluck(:date)
    assert_equal @today - 40, @city.filled_from
    assert_not @city.stale?
  end

  test "a day that has ended never changes; today's forecast does" do
    HouseholdCity.choose!(@household, @city)
    update(high: 20)
    changed, asked = update(high: 25)
    assert changed
    assert_equal [ @today ], asked[:recent]
    assert_equal 25, @city.city_temperatures.find_by(date: @today).high
    assert_equal 20, @city.city_temperatures.find_by(date: @today - 1).high
    assert_equal false, update(high: 25).first, "nothing new"
  end

  test "older meals added later fill in their days" do
    HouseholdCity.choose!(@household, @city)
    update
    meal_on(@today - 30)
    assert_predicate @city, :stale?
    _, asked = update
    assert_equal ((@today - 30)..(@today - 8)).to_a, asked[:past]
  end

  test "a mistyped year doesn't ask for centuries" do
    meal_on(Date.new(24, 1, 1))
    HouseholdCity.choose!(@household, @city)
    _, asked = update
    assert_empty asked[:past]
  end

  test "in use: a household's current city, and the one it just left" do
    old = City.create!(name: "Madrid", latitude: 40.4, longitude: -3.7, time_zone: "Europe/Madrid")
    assert_empty City.in_use
    HouseholdCity.choose!(@household, old)
    HouseholdCity.choose!(@household, @city)
    assert_equal [ @city, old ].sort_by(&:id), City.in_use.sort_by(&:id)
    travel 4.days
    assert_equal [ @city ], City.in_use.to_a
  end

  test "the hourly job asks only for the cities that need it" do
    HouseholdCity.choose!(@household, @city)
    update
    assert_no_enqueued_jobs(only: CityTemperaturesJob) { RefreshTemperaturesJob.perform_now }
    travel 4.hours
    assert_enqueued_with(job: CityTemperaturesJob, args: [ @city ]) { RefreshTemperaturesJob.perform_now }
  end
end
