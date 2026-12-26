# Moves a household's clock to another time zone: on a trip together with the city its
# temperatures are for, or by itself from My household. A meal's time is stored in UTC, so
# every saved meal is shifted by the difference and still reads the time that was typed.
# Things recorded at an instant (one-tap care) show that instant on the new clock.
class TimeZoneChange < ApplicationRecord
  include RefreshesHouseholdPages

  UNDO_FOR = HouseholdCity::UNDO_FOR

  belongs_to :household
  belongs_to :household_city, optional: true

  # The city, when given, is used from today on. On a trip a household that never chose one
  # keeps having no temperatures; first_city: true when the person picked the city themselves. Returns nil when the time zone is unknown or already set.
  def self.switch!(household, zone, city: nil, first_city: false)
    return unless zone.is_a?(String) && ActiveSupport::TimeZone[zone]

    household.with_lock do
      owner = household.owner.lock!
      from = owner.timezone
      next if from == zone

      owner.update_columns(message_locale: owner.message_language.to_s) if owner.message_locale.blank?
      move_clock(household, from, zone)
      current = household.current_city_choice
      choice = HouseholdCity.choose!(household, city, notice_hidden: true) if city && (current || first_city)
      create!(household: household, household_city: (choice if choice != current), from_zone: from, to_zone: zone)
    end
  end

  # Inside the household's lock only. Shifts the saved meals (no callbacks: nothing about them changed) and the owner's time zone.
  def self.move_clock(household, from, to)
    seconds = Tracker.feed_time_offset(from) - Tracker.feed_time_offset(to)
    trackers = Tracker.where(pet_id: household.pets.select(:id)).where.not(feed_time: nil)
    trackers.update_all(Tracker.shifted_feed_time_sql(seconds)) unless seconds.zero?
    household.owner.update_columns(timezone: to, updated_at: Time.current)
  end
  def undoable? = created_at > UNDO_FOR.ago && household.last_time_zone_change == self

  # Puts the time zone and the city back as they were, with any city chosen since. Meals
  # added in the meantime keep the times that were typed, like all the others.
  def undo!
    household.with_lock do
      next unless undoable?

      household.owner.lock!
      self.class.move_clock(household, to_zone, from_zone)
      cities = household.household_cities.where(id: household_city_id..) if household_city_id
      destroy!
      cities&.destroy_all
    end
  end
end
