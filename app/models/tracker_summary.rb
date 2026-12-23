# The four tiles at the top of a cat's trackers page: the wet and the dry food it
# ate today and yesterday, its average favorite score this week, and its latest weight. Always from
# all of the cat's meals (not the searched ones), with "today" on the given clock.
class TrackerSummary
  WEEK = 7

  # Grams served and eaten over some of a day's meals. A meal without its
  # leftover yet counts as served but not eaten.
  Totals = Data.define(:meals, :served, :eaten) do
    def self.of(trackers)
      new(meals: trackers.size,
          served: trackers.sum { |meal| meal.amount.to_f }.round(1),
          eaten: trackers.sum { |meal| meal.total_ate_amount.to_f }.round(1))
    end

    # Share of the served grams eaten, 0-100, or nil when nothing was served.
    def percent = (served.positive? ? (eaten / served * 100).clamp(0, 100).round : nil)
  end

  attr_reader :today

  def initialize(pet, time_zone)
    @pet = pet
    @time_zone = time_zone
    @today = Time.find_zone(time_zone)&.today || Date.current
  end

  def yesterday = today - 1

  # Today's and yesterday's meals, read in one query.
  def todays_meals = meals_on(today)
  def yesterdays_meals = meals_on(yesterday)

  def wet_today = wet(todays_meals)
  def dry_today = dry(todays_meals)
  def kibble_today = Totals.of(todays_meals.select(&:kibble?))
  def freeze_dried_today = Totals.of(todays_meals.select(&:freeze_dried?))

  def wet_yesterday = wet(yesterdays_meals)
  def dry_yesterday = dry(yesterdays_meals)
  def kibble_yesterday = Totals.of(yesterdays_meals.select(&:kibble?))
  def freeze_dried_yesterday = Totals.of(yesterdays_meals.select(&:freeze_dried?))

  # The average favorite score of the finished meals of the last 7 days (today
  # included), or nil without any.
  def week_score = average_score(today - (WEEK - 1)..today)

  # How far it moved from the 7 days before, or nil if either week has no meals.
  def week_score_change
    before = average_score(today - (2 * WEEK - 1)..today - WEEK)
    (week_score - before).round(1) if week_score && before
  end

  def latest_weight
    @latest_weight ||= newest_first(@pet.trackers.where.not(weight: nil)).first
  end

  def total_meals = @total_meals ||= @pet.trackers.count

  def last_meal
    @last_meal ||= newest_first(@pet.trackers).first
  end

  private

  def meals_on(date)
    @two_days ||= @pet.trackers.where(date: yesterday..today).group_by(&:date)
    @two_days.fetch(date, [])
  end

  def wet(meals) = Totals.of(meals.select(&:wet?))
  # Dry is kibble and freeze-dried, as in the chart.
  def dry(meals) = Totals.of(meals.select { |meal| meal.kibble? || meal.freeze_dried? })

  def newest_first(trackers)
    trackers.newest_first(@time_zone)
  end

  def average_score(dates)
    @pet.trackers.where(date: dates).where.not(total_ate_amount: nil).average(:favorite_score)&.to_f&.round(1)
  end
end
