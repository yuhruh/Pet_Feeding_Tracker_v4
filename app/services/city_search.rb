# What the city pop-up lists: the big cities of the household's time zone before anything
# is typed, then the cities the app knows by name (in any of its languages), then the
# weather service's search.
class CitySearch
  LIMIT = 8

  attr_reader :cities

  def initialize(words, time_zone)
    @words = words.to_s.squish.first(60)
    @time_zone = time_zone
    @failed = false
    @cities = @words.empty? ? suggestions : results
  end

  def suggestions? = @words.empty?
  def failed? = @failed

  private

  def suggestions
    known = City.known.select { |entry| entry["suggested"] && entry["zone"] == @time_zone }
    return known.map { |entry| City.build_known(entry) } if known.any?

    # Europe/Madrid → Madrid. A name that isn't a city there (Etc/UTC) suggests nothing.
    name = @time_zone.split("/").last.tr("_", " ")
    search(name).select { |city| city.time_zone == @time_zone }.first(1)
  end

  def results
    known = City.known.select { |entry| names(entry).any? { |name| name.start_with?(plain(@words)) } }.map { |entry| City.build_known(entry) }
    found = @words.length < 2 ? [] : search(@words)
    (known + found.reject { |city| known.any? { |other| same_place?(city, other) } }).first(LIMIT)
  end

  def search(words)
    Rails.cache.fetch([ "city_search", I18n.locale, words.downcase ], expires_in: 1.day) { OpenMeteo.search(words).map(&:attributes) }.map { |attributes| City.new(attributes) }
  rescue OpenMeteo::Error => error
    Rails.logger.warn("[CitySearch] #{error.message}")
    @failed = true
    []
  end

  def names(entry) = [ *entry.values_at("en", "zh-TW", "ja"), *entry["also"] ].map { |name| plain(name) }

  # 桃園市 and "Taoyuan City" are 桃園 and Taoyuan.
  def plain(name)
    text = name.downcase.sub(/\s+(city|county)\z/, "")
    text.length > 2 ? text.sub(/[市縣県都府]\z/, "") : text
  end

  def same_place?(one, other)
    (one.latitude - other.latitude).abs < 0.15 && (one.longitude - other.longitude).abs < 0.15
  end
end
