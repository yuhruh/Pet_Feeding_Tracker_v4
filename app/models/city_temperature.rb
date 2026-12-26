# One city's highest and lowest outdoor temperature on one day, in °C. Not settled:
# the day isn't over yet, so the numbers are a forecast.
class CityTemperature < ApplicationRecord
  belongs_to :city
end
