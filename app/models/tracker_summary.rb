# The four tiles at the top of a cat's trackers page: what it ate today, today's
# meals, its average favorite score this week, and its latest weight. Always from
# all of the cat's meals (not the searched ones), with "today" on the given clock.
class TrackerSummary
  WEEK = 7

  attr_reader :today

  def initialize(pet, time_zone)
    @pet = pet
    @time_zone = time_zone
    @today = Time.find_zone(time_zone)&.today || Date.current
  end

  def todays_meals
    @todays_meals ||= @pet.trackers.where(date: today).to_a
  end

  def served_today = todays_meals.sum { |meal| meal.amount.to_f }.round(1)
  def eaten_today = todays_meals.sum { |meal| meal.total_ate_amount.to_f }.round(1)
  def meals_today = todays_meals.size

  # Today's meals still waiting for their revisit times or leftover.
  def unfinished_today
    todays_meals.count { |meal| meal.come_back_to_eat.blank? || meal.left_amount.nil? }
  end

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

  def newest_first(trackers)
    trackers.newest_first(@time_zone)
  end

  def average_score(dates)
    @pet.trackers.where(date: dates).where.not(total_ate_amount: nil).average(:favorite_score)&.to_f&.round(1)
  end
end
