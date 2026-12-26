# The household's jobs for the to-do strip on a cat's Trackers page: the reminders
# from Today's "Needs doing" (HouseholdDay#needs_doing) and, for the owner, dry food
# bags about to run out. Each item sits in one bucket: :overdue, :today or :soon
# (reminders due tomorrow, bags that run out within DryFoodsHelper::AMBER_DAYS).
class TodoList
  BUCKETS = %i[overdue today soon].freeze

  # kind :job carries due (HouseholdDay::Due); kind :food carries food and days
  # (days until it runs out; 0 when it runs out today or is empty).
  Item = Struct.new(:kind, :bucket, :due, :food, :days, keyword_init: true) do
    def job? = kind == :job
    def food? = kind == :food
  end

  attr_reader :household, :day, :today

  # with_food: only the owner looks after the dry food storage.
  def initialize(household, user:, with_food:, now: Time.current)
    @household = household
    @user = user
    @with_food = with_food
    @now = now
    @day = HouseholdDay.new(household)
    @today = now.in_time_zone(TodoList.zone_of(user)).to_date
  end

  def self.zone_of(user) = ActiveSupport::TimeZone[user.timezone.to_s] || Time.zone

  def items
    @items ||= (job_items + food_items).sort_by { |item| BUCKETS.index(item.bucket) }
  end

  def bucket(name) = items.select { |item| item.bucket == name }
  def count(name) = bucket(name).size

  # Overdue and due today: what the strip and the To do button's badge are about.
  def urgent = items.reject { |item| item.bucket == :soon }
  def urgent? = urgent.any?

  # The person tapped "Hide today" on their own today.
  def hidden? = @user.todo_hidden_on == today

  private

  JOB_BUCKETS = { overdue: :overdue, today: :today, tomorrow: :soon }.freeze

  def job_items
    day.needs_doing(now: @now).filter_map do |due|
      bucket = JOB_BUCKETS[due.state]
      Item.new(kind: :job, bucket: bucket, due: due) if bucket
    end
  end

  def food_items
    return [] unless @with_food

    household.dry_foods.in_storage.filter_map do |food|
      days = days_left(food)
      next if days.nil? || days > DryFoodsHelper::AMBER_DAYS

      Item.new(kind: :food, bucket: days <= 0 ? :today : :soon, food: food, days: [ days, 0 ].max)
    end.sort_by(&:days)
  end

  # Days until the bag runs out at its usual rate; 0 when it's empty; nil when no
  # meal has come from it yet.
  def days_left(food)
    return 0 if food.left_amount && food.left_amount.to_d <= 0 && food.total_ate_amount.to_d.positive?
    return unless food.days_remaining

    (food.days_remaining - today).to_i
  end
end
