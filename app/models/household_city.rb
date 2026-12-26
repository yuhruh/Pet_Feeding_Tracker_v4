# The city a household's temperatures are for, from one day on. The first city also
# covers every earlier day (starts_on nil); a later one starts the day it's chosen, so
# the days before keep the temperatures they had.
class HouseholdCity < ApplicationRecord
  include RefreshesHouseholdPages

  UNDO_FOR = 24.hours

  belongs_to :household
  belongs_to :city
  has_many :time_zone_changes, dependent: :nullify

  after_create_commit { CityTemperaturesJob.perform_later(city) }

  def self.choose!(household, city, **attributes)
    household.with_lock do
      current = household.current_city_choice
      next current if current&.city_id == city.id

      household.household_cities.create!(city: city, starts_on: (household.time_zone.today if current), **attributes)
    end
  end

  def undoable? = created_at > UNDO_FOR.ago && latest?

  # The choice right before this one, which Undo goes back to.
  def replaced = household.household_cities.where(id: ...id).order(:id).last

  # The city of the days before this one, leaving out others chosen the same day.
  def previous
    household.household_cities.where(id: ...id).order(:id).select { |choice| choice.starts_on.nil? || starts_on.nil? || choice.starts_on < starts_on }.last
  end

  private

  def latest? = !household.household_cities.exists?(id: (id + 1)..)
end
