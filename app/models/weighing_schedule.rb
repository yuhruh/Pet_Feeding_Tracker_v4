# When one pet is due a weighing: Pet#weigh_every_days after it was last weighed (or
# added, if it never was), and again that long after each reminder until it's weighed.
# A weight counts whether it was saved with a meal or tapped on the Today page.
class WeighingSchedule
  attr_reader :pet

  def initialize(pet, now: Time.current)
    @pet = pet
    @zone = ActiveSupport::TimeZone[pet.timezone.to_s] || ActiveSupport::TimeZone["UTC"]
    @today = now.in_time_zone(@zone).to_date
  end

  # nil when it was never weighed.
  def last_weighed_on
    return @last_weighed_on if defined?(@last_weighed_on)

    tapped_at = pet.care_events.kept.weight.maximum(:occurred_at)
    @last_weighed_on = [ pet.trackers.where.not(weight: nil).maximum(:date), tapped_at&.in_time_zone(@zone)&.to_date ].compact.max
  end

  def counted_from = last_weighed_on || pet.created_at.in_time_zone(@zone).to_date

  def counted_from_time = @zone.local(counted_from.year, counted_from.month, counted_from.day)

  def days_since = (@today - counted_from).to_i

  # The day the next reminder is for. When several were missed it's the latest of them,
  # so they come as one.
  def due_on
    from = last_reminded_on || counted_from
    from + ([ (@today - from).to_i / pet.weigh_every_days, 1 ].max * pet.weigh_every_days)
  end

  def due? = pet.weigh_reminders? && due_on <= @today

  # Weighing again changes the first part, which starts a new count.
  def key = "#{key_prefix}#{due_on.iso8601}"

  private

  def key_prefix = "#{PetWeightReminders::KEY_PREFIX}#{pet.id}:#{counted_from.iso8601}:"

  def last_reminded_on
    return @last_reminded_on if defined?(@last_reminded_on)

    @last_reminded_on = CareReminder.where(user: pet.owner).where("key LIKE ?", "#{key_prefix}%").maximum(:due_on)
  end
end
