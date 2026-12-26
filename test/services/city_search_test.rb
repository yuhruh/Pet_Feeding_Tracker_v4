require "test_helper"
require "minitest/mock"

class CitySearchTest < ActiveSupport::TestCase
  def names(words, zone: "Asia/Taipei", found: [])
    OpenMeteo.stub(:search, found) { CitySearch.new(words, zone).cities.map(&:display_name) }
  end

  def place(name, latitude, longitude, zone) = City.new(name: name, region: "R", latitude: latitude, longitude: longitude, time_zone: zone)

  test "suggests the big cities of the time zone, in the page's language" do
    assert_equal [ "Taipei", "New Taipei", "Taoyuan", "Taichung", "Tainan", "Kaohsiung" ], names("")
    I18n.with_locale(:"zh-TW") { assert_includes names(""), "桃園" }
    assert_includes names("", zone: "Asia/Tokyo"), "Osaka"
  end

  test "suggests the time zone's own city elsewhere, and nothing for a zone without one" do
    iowa = place("Madrid", 41.9, -93.8, "America/Chicago")
    assert_equal "Madrid", names("", zone: "Europe/Madrid").first
    assert_equal [ "Bilbao" ], names("", zone: "Europe/Bilbao", found: [ iowa, place("Bilbao", 43.2, -2.9, "Europe/Bilbao") ])
    assert_empty names("", zone: "Etc/UTC", found: [ iowa ])
  end

  test "finds a known city by any of its names" do
    [ "桃園", "桃園市", "taoyuan", "Taoyuan City", "taoy" ].each { |words| assert_equal [ "Taoyuan" ], names(words), words }
    assert_equal [ "Taipei" ], names("臺北")
    assert_equal [ "Tokyo" ], names("東京都")
  end

  test "adds the service's places, without the known city twice" do
    found = [ place("Taoyuan", 24.9937, 121.297, "Asia/Taipei"), place("Taoyuan", 26.2, 100.5, "Asia/Shanghai") ]
    cities = OpenMeteo.stub(:search, found) { CitySearch.new("Taoyuan", "Asia/Taipei").cities }
    assert_equal [ "Asia/Taipei", "Asia/Shanghai" ], cities.map(&:time_zone)
  end

  test "still lists known cities when the service is down, and says so" do
    search = OpenMeteo.stub(:search, ->(*) { raise OpenMeteo::Error, "down" }) { CitySearch.new("Taoyuan", "Asia/Taipei") }
    assert_equal [ "Taoyuan" ], search.cities.map(&:display_name)
    assert_predicate search, :failed?
  end
end
