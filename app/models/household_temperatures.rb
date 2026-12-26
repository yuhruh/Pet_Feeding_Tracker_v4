# The highs and lows of a household's days, each from the city the household was in
# that day, as whole degrees in the household's unit.
class HouseholdTemperatures
  Day = Data.define(:high, :low, :forecast)

  def initialize(household)
    @fahrenheit = household.fahrenheit?
    @choices = household.household_cities.order(:id).to_a
  end

  # { date => Day } for the given dates that have a temperature.
  def on(dates)
    return {} if @choices.empty? || dates.empty?

    rows = CityTemperature.where(city_id: @choices.map(&:city_id).uniq, date: dates.min..dates.max)
                          .pluck(:city_id, :date, :high, :low, :settled)
                          .to_h { |city_id, date, *numbers| [ [ city_id, date ], numbers ] }
    dates.uniq.filter_map do |date|
      high, low, settled = rows[[ city_id_on(date), date ]]
      [ date, Day.new(high: degrees(high), low: degrees(low), forecast: !settled) ] if high
    end.to_h
  end

  private

  def city_id_on(date)
    @choices.reverse_each.find { |choice| choice.starts_on.nil? || choice.starts_on <= date }&.city_id
  end

  def degrees(celsius)
    (@fahrenheit ? celsius * 9 / 5 + 32 : celsius).round
  end
end
