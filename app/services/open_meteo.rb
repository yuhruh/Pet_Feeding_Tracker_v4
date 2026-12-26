require "net/http"

# The weather service (open-meteo.com): daily highs and lows by place, and a search for
# places. Free without a key for non-commercial use; its data is CC BY 4.0, so the app
# names it wherever the city is chosen. Only a place's position or the words typed in
# the city search are sent, never anything about the household.
module OpenMeteo
  class Error < StandardError; end

  USER_AGENT = "PetTrackerTemperatures/1.0".freeze
  MAX_BYTES = 2.megabytes
  FORECAST = "https://api.open-meteo.com/v1/forecast".freeze
  ARCHIVE = "https://archive-api.open-meteo.com/v1/archive".freeze
  SEARCH = "https://geocoding-api.open-meteo.com/v1/search".freeze
  # Its search knows languages by these names; zh finds the traditional characters too.
  LANGUAGES = { "en" => "en", "zh-TW" => "zh", "ja" => "ja" }.freeze
  # The archive is asked for this many days at a time.
  ARCHIVE_DAYS = 1000

  Day = Data.define(:date, :high, :low)

  class << self
    # The last days and today, whose numbers are a forecast.
    def recent_days(place, days:)
      daily(FORECAST, place, past_days: days, forecast_days: 1)
    end

    def past_days(place, dates)
      dates.each_slice(ARCHIVE_DAYS).flat_map do |slice|
        daily(ARCHIVE, place, start_date: slice.first.iso8601, end_date: slice.last.iso8601)
      end
    end

    # Unsaved cities matching the words, the biggest first as the service orders them.
    def search(words, locale: I18n.locale)
      results = get(SEARCH, name: words, count: 8, language: LANGUAGES.fetch(locale.to_s, "en"))["results"] || []
      results.filter_map do |found|
        next unless found["timezone"] && found["country"]

        City.new(name: found["name"], region: [ found["admin1"], found["country"] ].compact_blank.uniq.join(", "), country_code: found["country_code"],
                 latitude: found["latitude"], longitude: found["longitude"], time_zone: found["timezone"])
      end.select(&:valid?)
    end

    private

    def daily(url, place, **params)
      daily = get(url, latitude: place.latitude.to_f, longitude: place.longitude.to_f, timezone: place.time_zone,
                       daily: "temperature_2m_max,temperature_2m_min", **params).fetch("daily")
      daily.fetch("time").zip(daily.fetch("temperature_2m_max"), daily.fetch("temperature_2m_min")).filter_map do |date, high, low|
        Day.new(date: Date.iso8601(date), high: high, low: low) if high && low
      end
    rescue KeyError => error
      raise Error, "unexpected answer: #{error.message}"
    end

    def get(url, **params)
      uri = URI(url)
      uri.query = URI.encode_www_form(params)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 5
      http.read_timeout = 10
      body = +""
      http.request(Net::HTTP::Get.new(uri.request_uri, "User-Agent" => USER_AGENT)) do |response|
        raise Error, "#{uri.host} answered #{response.code}" unless response.code.to_i == 200

        response.read_body do |chunk|
          body << chunk
          raise Error, "response over #{MAX_BYTES} bytes" if body.bytesize > MAX_BYTES
        end
      end
      JSON.parse(body.force_encoding(Encoding::UTF_8))
    rescue SystemCallError, SocketError, Timeout::Error, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError, JSON::ParserError => error
      raise Error, "#{error.class}: #{error.message}"
    end
  end
end
