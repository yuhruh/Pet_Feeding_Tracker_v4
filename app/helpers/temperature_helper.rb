# Words for the "cooler and warmer days" card on the Trackers page.
module TemperatureHelper
  # "Up to 21°", "33° and over", "23–27°": the ends of all the pet's days are left open.
  def temperature_range_label(range, bounds)
    if range.min <= bounds.min && range.max < bounds.max then t("weather.compare.up_to", degrees: range.max)
    elsif range.max >= bounds.max && range.min > bounds.min then t("weather.compare.and_over", degrees: range.min)
    elsif range.min == range.max then "#{range.min}°"
    else "#{range.min}–#{range.max}°"
    end
  end

  # "+31 g", or "about the same" for a difference too small to mean anything.
  def eaten_difference(before, after)
    difference = after - before
    return t("weather.compare.same") if difference.abs <= [ 2, [ before, after ].max * 0.05 ].max

    "#{difference.positive? ? "+" : "−"}#{difference.abs} g"
  end

  # What a food's trend says in a few words, from the ranges with enough days.
  def trend_summary(bands, food, bounds)
    known = bands.reject(&:few?)
    averages = known.map { |band| band.average(food) }
    return if averages.size < 2
    return t("weather.compare.same") if averages.max - averages.min <= [ 2, averages.max * 0.1 ].max

    t("weather.compare.most_at", range: temperature_range_label(known.max_by { |band| band.average(food) }.range, bounds))
  end
end
