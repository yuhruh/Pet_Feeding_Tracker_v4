# Reminds one owner to weigh pets that are due (WeighingSchedule: how often is each
# pet's own setting, 14 days unless changed, or off).
# Run every hour by PetWeightRemindersJob, like HouseholdReminders by
# CareReminderJob; it sends between 9am and 9pm in the owner's time zone. A
# CareReminder row per pet and due date makes each reminder go out once, so
# a missed run is made up by the next one. Owners not active for INACTIVE_AFTER,
# or for longer than the pet's own interval, get nothing (at most one reminder
# after they leave, or two for a short interval).
class PetWeightReminders
  INACTIVE_AFTER = 15.days
  SEND_HOURS = HouseholdReminders::SEND_HOURS
  KEY_PREFIX = "weight:"

  Due = Struct.new(:pet, :last_weighed_on, :days_since, :due_on, :key, keyword_init: true)

  def initialize(user, now: Time.current)
    @user = user
    @now = now
  end

  # Sends what's due; returns the channel used, or nil when nothing was sent.
  def deliver
    local = @now.in_time_zone(ActiveSupport::TimeZone[@user.timezone.to_s] || ActiveSupport::TimeZone["UTC"])
    return unless SEND_HOURS.cover?(local.hour)

    dues = dues_for
    return if dues.empty?

    channel = PetWeightReminderNotifier.new(@user, dues).deliver
    record(dues, channel)
    channel
  end

  # The pets with reminders on that are due one not sent yet.
  def dues_for
    @user.owned_pets.where(weigh_reminders: true).includes(household: :owner).order(:id).filter_map do |pet|
      schedule = WeighingSchedule.new(pet, now: @now)
      next if !schedule.due? || inactive_for?(schedule)

      Due.new(pet: pet, last_weighed_on: schedule.last_weighed_on, days_since: schedule.days_since, due_on: schedule.due_on, key: schedule.key)
    end
  end

  private

  # Weighing the pet counts as being there too, so the first reminder always comes,
  # however long its interval.
  def inactive_for?(schedule)
    limit = [ INACTIVE_AFTER, (schedule.pet.weigh_every_days + 1).days ].max
    [ last_active, schedule.counted_from_time ].max < @now - limit
  end

  def last_active
    @last_active ||= [
      @user.sessions.maximum(:last_active_at),
      @user.current_sign_in_at,
      @user.created_at
    ].compact.max
  end

  def record(dues, channel)
    CareReminder.transaction do
      dues.each do |due|
        CareReminder.create!(household: due.pet.household, user: @user, key: due.key, due_on: due.due_on, channel: channel, sent_at: @now)
      end
    end
  end
end
