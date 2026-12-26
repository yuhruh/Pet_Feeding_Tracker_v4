# How much a pet eats on cooler and on warmer days: the average wet and dry grams eaten
# a day in two ranges of the day's high, and the same at every temperature (the trend).
# From all of the pet's meals, whatever the page is searching. A day counts once it's
# over, has a temperature and a meal with its eaten amount, and wasn't spent at a hotel.
class TemperatureComparison
  MINIMUM_DAYS = 20
  # The ranges it starts with: about this share of the days on either end.
  END_SHARE = 0.2
  # A side with fewer days than this says its average may not mean much.
  FEW_DAYS = 10
  BANDS = 5

  Day = Data.define(:date, :high, :wet, :dry)
  # A range of highs and its days. Averages are whole grams, and every total or
  # difference shown is made from those, so the card always adds up.
  Side = Data.define(:range, :days) do
    def count = days.size
    def sum(food) = days.sum(&food).round
    def average(food) = days.empty? ? 0 : (days.sum(&food) / days.size).round
    def total = average(:wet) + average(:dry)
    def few? = count < FEW_DAYS
    def param = "#{range.min}..#{range.max}"
  end

  # "10..21" from the address, or nil when it isn't two whole degrees in order.
  def self.parse(text)
    from, to = text.to_s.match(/\A(-?\d{1,3})\.\.(-?\d{1,3})\z/)&.captures&.map(&:to_i)
    from..to if from && from <= to
  end

  attr_reader :days

  def initialize(pet, cooler: nil, warmer: nil)
    @pet = pet
    @days = load_days
    @chosen = [ self.class.parse(cooler), self.class.parse(warmer) ]
  end

  def ready? = days.size >= MINIMUM_DAYS && starting_ranges.present?
  def bounds = @bounds ||= Range.new(*days.map(&:high).minmax)
  def cooler = @cooler ||= side(ranges.first)
  def warmer = @warmer ||= side(ranges.last)
  def changed? = ranges != starting_ranges
  def dates_in(range) = days.select { |day| range.cover?(day.high) }.map(&:date)

  # { high => how many days }, for the slider's "Use 23–27° · 181 days".
  def days_by_high = days.map(&:high).tally

  # Five ranges for the trend, five degrees each (more in a wide climate); the last
  # one starts where the hottest days are.
  def bands
    @bands ||= begin
      highs = days.map(&:high).sort
      cold, hot = highs[(highs.size * 0.05).floor], highs[(highs.size * 0.95).floor]
      step = @pet.household.fahrenheit? ? 10 : 5
      step *= 2 if hot - cold > step * (BANDS + 1)
      top = hot.floor(-1) + ((hot % 10) / step) * step
      starts = (0...BANDS).map { |index| top - (BANDS - 1 - index) * step }
      starts.each_with_index.map do |start, index|
        side((index.zero? ? [ bounds.min, start ].min : start)..(index == BANDS - 1 ? [ bounds.max, start ].max : start + step - 1))
      end
    end
  end

  private

  def side(range) = Side.new(range: range, days: days.select { |day| range.cover?(day.high) })

  # The chosen ranges, when they're in order and share no degree; otherwise the starting ones.
  def ranges
    @ranges ||= begin
      cooler, warmer = @chosen.zip(starting_ranges).map { |chosen, starting| chosen || starting }
      cooler.max < warmer.min ? [ cooler, warmer ] : starting_ranges
    end
  end

  # The degree on either end where the share of days comes nearest to a fifth.
  def starting_ranges
    return @starting_ranges if defined?(@starting_ranges)

    share = ->(range) { (dates_in(range).size / days.size.to_f - END_SHARE).abs }
    cool = bounds.min_by { |high| share.(bounds.min..high) }
    warm = bounds.min_by { |high| share.(high..bounds.max) }
    @starting_ranges = ([ bounds.min..cool, warm..bounds.max ] if cool < warm)
  end

  def load_days
    return [] unless @pet.household

    eaten = @pet.trackers.where.not(total_ate_amount: nil).where.not(food_type: "other").group(:date, :food_type).sum(:total_ate_amount)
    dates = eaten.keys.map(&:first).uniq - @pet.trackers.at_hotel.distinct.pluck(:date)
    HouseholdTemperatures.new(@pet.household).on(dates).reject { |_, temperature| temperature.forecast }.map do |date, temperature|
      Day.new(date: date, high: temperature.high, wet: eaten[[ date, "wet" ]].to_f,
              dry: eaten[[ date, "kibble" ]].to_f + eaten[[ date, "freeze_dried" ]].to_f)
    end.sort_by(&:date)
  end
end
