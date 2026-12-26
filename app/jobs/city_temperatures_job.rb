# Fetches a city's missing temperatures, then refreshes the open pages of the households there.
class CityTemperaturesJob < ApplicationJob
  queue_as :default
  limits_concurrency key: ->(city) { city.id }, duration: 5.minutes
  retry_on OpenMeteo::Error, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  def perform(city)
    return unless city.update_temperatures!

    city.households.each { |household| Turbo::StreamsChannel.broadcast_refresh_later_to(household) }
  end
end
