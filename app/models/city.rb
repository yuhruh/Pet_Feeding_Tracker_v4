# A place the outdoor temperatures are for. Known cities (config/cities.yml) carry
# their name in the three languages; the others keep the name the search gave.
class City < ApplicationRecord
  # The archive of past weather runs about a week behind; newer days come with the forecast.
  RECENT_DAYS = 7
  LONGEST_CATCH_UP = 90
  REFRESH_EVERY = 3.hours
  # No meals before this; a mistyped year must not ask for a century of weather.
  EARLIEST = Date.new(2000, 1, 1)
  ATTRIBUTES = %w[key name region country_code latitude longitude time_zone].freeze

  has_many :city_temperatures, dependent: :delete_all
  has_many :household_cities, dependent: :destroy
  has_many :households, -> { distinct }, through: :household_cities

  validates :name, presence: true, length: { maximum: 120 }
  validates :latitude, numericality: { in: -90..90 }
  validates :longitude, numericality: { in: -180..180 }
  validates :time_zone, inclusion: { in: ->(_) { TZInfo::Timezone.all_identifiers } }

  # A household's current city, or one it left in the last days (its last day there
  # still has to be settled).
  scope :in_use, -> {
    current = HouseholdCity.group(:household_id).select("MAX(id)")
    moving = HouseholdCity.where(created_at: 3.days.ago..).select(:household_id)
    where(id: HouseholdCity.where(id: current).or(HouseholdCity.where(household_id: moving)).select(:city_id))
  }

  class << self
    def known
      @known ||= YAML.load_file(Rails.root.join("config/cities.yml")).map(&:freeze).freeze
    end

    def build_known(entry)
      new(key: entry["key"], name: entry["en"], country_code: entry["country"], time_zone: entry["zone"],
          latitude: entry["at"].first, longitude: entry["at"].last)
    end

    # The person sends back the city they tapped as a signed token, so nobody can
    # rename a place other households share.
    def from_token(token)
      attributes = verifier.verified(token.to_s, purpose: :city) or return
      place = attributes.slice("latitude", "longitude", "name")
      create_or_find_by!(place) { |city| city.assign_attributes(attributes.slice(*ATTRIBUTES)) }
    end

    def verifier = Rails.application.message_verifier("cities")
  end

  def token
    self.class.verifier.generate(attributes.slice(*ATTRIBUTES).merge("latitude" => latitude.to_s, "longitude" => longitude.to_s), purpose: :city)
  end

  def display_name
    entry = key && self.class.known.find { |known| known["key"] == key }
    entry ? entry[I18n.locale.to_s] || entry["en"] : name
  end

  # "Catalonia, Spain" under the name in the list of results.
  def place
    region.presence || I18n.t("weather.countries.#{country_code}", default: country_code.to_s)
  end

  def today = Time.find_zone!(time_zone).today

  def stale?
    refreshed_at.nil? || refreshed_at < REFRESH_EVERY.ago || filled_from.nil? || filled_from > first_day_needed ||
      !city_temperatures.exists?(date: today)
  end

  # Fetches what is missing: the last days and today's forecast first, then the
  # earlier days of a household that just chose this city. A day that has ended is
  # saved once and never changes again. Returns whether anything changed.
  def update_temperatures!
    now = today
    last_settled = city_temperatures.where(settled: true).maximum(:date)
    from = [ last_settled ? last_settled + 1 : now - RECENT_DAYS, now - LONGEST_CATCH_UP ].max
    changed = from <= now && save_days(OpenMeteo.recent_days(self, days: (now - from).to_i), today: now)
    update!(filled_from: from) if filled_from.nil?

    needed = first_day_needed
    if needed < filled_from
      changed = save_days(OpenMeteo.past_days(self, needed..(filled_from - 1)), today: now) || changed
      update!(filled_from: needed)
    end
    update!(refreshed_at: Time.current)
    changed
  end

  private

  # The first meal of any household whose first city this is, or the day one moved here.
  def first_day_needed
    first_meals = Tracker.joins(:pet).where(pets: { household_id: household_cities.where(starts_on: nil).select(:household_id) }).where(date: EARLIEST..)
    [ first_meals.minimum(:date), household_cities.minimum(:starts_on), today ].compact.min
  end

  def save_days(days, today:)
    saved = city_temperatures.where(date: days.map(&:date)).index_by(&:date)
    rows = days.filter_map do |day|
      old = saved[day.date]
      settled = day.date < today
      next if old&.settled? || (old && [ old.high, old.low, old.settled ] == [ day.high.to_d, day.low.to_d, settled ])

      { city_id: id, date: day.date, high: day.high, low: day.low, settled: settled }
    end
    return false if rows.empty?

    CityTemperature.upsert_all(rows, unique_by: %i[city_id date])
    true
  end
end
