# A device on another clock than its household's: which place to ask about, and which city
# the temperatures would move to.
class Trip
  attr_reader :household, :zone

  def initialize(household, zone_name)
    @household = household
    @zone = ActiveSupport::TimeZone[zone_name] if zone_name.is_a?(String) && zone_name.include?("/")
  end

  # Nothing to ask while both clocks show the same time (Taipei and Manila).
  def away? = zone.present? && zone.now.utc_offset != household.time_zone.now.utc_offset

  # Back home it's the city the household used there; elsewhere the time zone's own city,
  # or nil when none is known (the time can still change).
  def city
    return @city if defined?(@city)

    name = zone.tzinfo.name
    @city = household.household_cities.includes(:city).order(id: :desc).map(&:city).find { |city| city.time_zone == name } ||
            CitySearch.new("", name).cities.first
  end

  def changes_temperature? = household.current_city_choice.present? && city.present?
  def place = city&.display_name || self.class.zone_name(zone.tzinfo.name)

  # "Asia/Taipei" → Taipei, in the page's language when the city is a known one.
  def self.zone_name(name)
    known = City.known.find { |entry| entry["zone"] == name }
    known ? City.build_known(known).display_name : name.to_s.split("/").last.to_s.tr("_", " ")
  end
end
