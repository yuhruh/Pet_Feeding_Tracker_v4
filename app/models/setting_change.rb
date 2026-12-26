# A change of the household's city, time zone or both, in the words its pop-up, message
# and Undo use. Wraps the HouseholdCity or TimeZoneChange that made it.
class SettingChange
  attr_reader :record

  # The newest change while it can be undone, unless its message was closed. An older one
  # doesn't take its place: that keeps its Undo under its setting.
  def self.to_announce(household)
    newest = [ household.current_city_choice, household.last_time_zone_change ].compact.select(&:undoable?).max_by(&:created_at)
    new(newest) if newest && !newest.notice_hidden?
  end

  # flash carries which change was just made: { "kind" => "city", "id" => 3 }.
  def self.from_flash(household, data)
    return unless data.is_a?(Hash)

    records = data["kind"] == "city" ? household.household_cities : household.time_zone_changes
    records.find_by(id: data["id"])&.then { |record| new(record) }
  end

  def initialize(record)
    @record = record
  end

  def kind
    return :city if record.is_a?(HouseholdCity)

    record.household_city_id ? :both : :time_zone
  end

  def city = kind == :city ? record : record.household_city
  def flash_data = { "kind" => (kind == :city ? "city" : "time_zone"), "id" => record.id }
  def undo_until = record.created_at + record.class::UNDO_FOR
  def ==(other) = other.is_a?(SettingChange) && record == other.record

  # nil when it's the household's first city.
  def from = kind == :time_zone ? Trip.zone_name(record.from_zone) : city.replaced&.city&.display_name
  def to = kind == :time_zone ? Trip.zone_name(record.to_zone) : city.city.display_name
end
