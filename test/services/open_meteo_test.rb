require "test_helper"
require "minitest/mock"

class OpenMeteoTest < ActiveSupport::TestCase
  Response = Struct.new(:code, :body) do
    def read_body = yield(body)
  end

  class FakeHTTP
    attr_accessor :use_ssl, :open_timeout, :read_timeout
    attr_reader :paths

    def initialize(code, body)
      @response = Response.new(code, body)
      @paths = []
    end

    def request(request)
      @paths << URI.decode_www_form_component(request.path)
      yield @response
    end
  end

  setup { @city = City.new(name: "Taoyuan", latitude: 24.99, longitude: 121.3, time_zone: "Asia/Taipei") }

  def answer(json, code: "200", &block)
    http = FakeHTTP.new(code, json.is_a?(String) ? json : json.to_json)
    Net::HTTP.stub(:new, http, &block)
    http
  end

  test "reads the days and leaves out one without numbers" do
    days = nil
    http = answer({ daily: { time: %w[2026-12-24 2026-12-25 2026-12-26], temperature_2m_max: [ 26.5, nil, 12.4 ], temperature_2m_min: [ 18.8, 12.4, 9.4 ] } }) do
      days = OpenMeteo.recent_days(@city, days: 2)
    end
    assert_equal [ [ Date.new(2026, 12, 24), 26.5, 18.8 ], [ Date.new(2026, 12, 26), 12.4, 9.4 ] ], days.map { |day| [ day.date, day.high, day.low ] }
    assert_match(/latitude=24.99&longitude=121.3&timezone=Asia\/Taipei/, http.paths.first)
    assert_match(/past_days=2&forecast_days=1/, http.paths.first)
  end

  test "asks the archive for a long time in parts" do
    http = answer({ daily: { time: [], temperature_2m_max: [], temperature_2m_min: [] } }) do
      OpenMeteo.past_days(@city, Date.new(2022, 1, 1)..Date.new(2026, 1, 1))
    end
    assert_equal 2, http.paths.size
    assert_match(/start_date=2022-01-01&end_date=2024-09-26/, http.paths.first)
  end

  test "finds places with their region and country" do
    cities = nil
    http = answer({ results: [ { name: "Barcelona", admin1: "Catalonia", country: "Spain", country_code: "ES", latitude: 41.39, longitude: 2.16, timezone: "Europe/Madrid" },
                               { name: "Nowhere", latitude: 1, longitude: 1 } ] }) { cities = OpenMeteo.search("Barcelona", locale: :"zh-TW") }
    assert_equal [ "Barcelona" ], cities.map(&:name)
    assert_equal "Catalonia, Spain", cities.first.place
    assert_match(/language=zh/, http.paths.first)
  end

  test "an error page, a broken answer and a lost connection are all OpenMeteo::Error" do
    assert_raises(OpenMeteo::Error) { answer("busy", code: "429") { OpenMeteo.search("x") } }
    assert_raises(OpenMeteo::Error) { answer("<html>") { OpenMeteo.search("x") } }
    assert_raises(OpenMeteo::Error) { answer({ error: true }) { OpenMeteo.recent_days(@city, days: 1) } }
    assert_raises(OpenMeteo::Error) { Net::HTTP.stub(:new, ->(*) { raise SocketError }) { OpenMeteo.search("x") } }
  end
end
