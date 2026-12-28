# A country's name in the app's three languages and its time zones (config/countries.yml,
# made from the tz database's zone.tab and the browser's own country names).
class Country
  DATA = YAML.load_file(Rails.root.join("config/countries.yml")).freeze
  CODE_BY_ZONE = DATA.each_with_object({}) { |(code, country), zones| country["zones"].each { |zone| zones[zone] = code } }.freeze
  # Old names some browsers still send.
  OLD_ZONES = {
    "Asia/Calcutta" => "IN", "Asia/Katmandu" => "NP", "Asia/Saigon" => "VN", "Asia/Rangoon" => "MM", "Asia/Dacca" => "BD",
    "Asia/Macao" => "MO", "Europe/Kiev" => "UA", "America/Buenos_Aires" => "AR", "America/Indianapolis" => "US",
    "America/Louisville" => "US", "America/Godthab" => "GL", "Atlantic/Faeroe" => "FO"
  }.freeze

  attr_reader :code

  # "Asia/Taipei" or Rails' "Taipei"; nil for a zone of no country (UTC) or an unknown one.
  def self.for_time_zone(name)
    name = name.to_s
    code = CODE_BY_ZONE[name] || OLD_ZONES[name] || CODE_BY_ZONE[ActiveSupport::TimeZone::MAPPING[name]]
    new(code) if code
  end

  def initialize(code)
    @code = code
  end

  def name = DATA.dig(code, I18n.locale.to_s) || DATA.dig(code, "en") || code

  # The two letters as regional indicators: "TW" → 🇹🇼
  def flag = code.each_char.map { |letter| (letter.ord + 127_397).chr("UTF-8") }.join
end
