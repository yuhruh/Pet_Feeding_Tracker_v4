# The city a household's temperatures are for, from one day on. The first city also
# covers every earlier day (starts_on nil); a later one starts the day it's chosen, so
# the days before keep the temperatures they had.
class HouseholdCity < ApplicationRecord
  include RefreshesHouseholdPages

  UNDO_FOR = 24.hours

  belongs_to :household
  belongs_to :city

  after_create_commit { CityTemperaturesJob.perform_later(city) }

  def self.choose!(household, city)
    household.with_lock do
      current = household.current_city_choice
      next current if current&.city_id == city.id

      household.household_cities.create!(city: city, starts_on: (household.time_zone.today if current))
    end
  end

  def undoable? = created_at > UNDO_FOR.ago && latest?
  def previous = household.household_cities.where(id: ...id).order(:id).last

  private

  def latest? = !household.household_cities.exists?(id: (id + 1)..)
end
