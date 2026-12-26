# Every hour: the cities in use whose forecast is a few hours old, whose new day has
# begun, or whose household added older meals.
class RefreshTemperaturesJob < ApplicationJob
  queue_as :default

  def perform
    City.in_use.find_each { |city| CityTemperaturesJob.perform_later(city) if city.stale? }
  end
end
