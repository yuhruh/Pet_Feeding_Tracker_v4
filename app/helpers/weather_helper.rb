# Messages about a changed city, time zone or unit (weather/_notice, weather/_changed).
module WeatherHelper
  GREEN = "border-emerald-200 bg-emerald-50 text-emerald-950 dark:border-emerald-500/30 dark:bg-emerald-950 dark:text-emerald-50".freeze

  def setting_changed_message(change)
    return t("weather.changed.first_city", to: change.to) unless change.from

    t("weather.changed.message.#{change.kind}", from: change.from, to: change.to)
  end

  # What it means for the records: from which day, and that meals keep their times.
  def setting_changed_detail(change)
    parts = []
    if change.city
      earlier = change.city.previous&.city&.display_name
      parts << (change.city.starts_on && earlier ? t("weather.changed.from_today", city: earlier) : t("weather.earlier_days_too"))
      parts << t("weather.loading") if change.city.city.refreshed_at.nil?
    end
    parts << t("weather.trip.meals_keep") unless change.kind == :city
    parts.join(" ")
  end

  # "today 14:10" or "tomorrow 14:10", on the household's clock.
  def undo_until(change)
    zone = change.record.household.time_zone
    local = change.undo_until.in_time_zone(zone)
    t("weather.changed.until_#{local.to_date == zone.today ? "today" : "tomorrow"}", time: local.strftime("%H:%M"))
  end

  def undo_setting_button(change, **options)
    button_to t("weather.undo"), (change.kind == :city ? household_city_path : household_time_zone_path), method: :delete, params: { id: change.record.id }, **options
  end

  # "16:10 · 7 h behind", with the short "−7 h" on a narrow phone.
  def clock_and_difference(zone, reference)
    minutes = (zone.now.utc_offset - reference.now.utc_offset) / 60
    return zone.now.strftime("%H:%M") if minutes.zero?

    hours = (minutes.abs / 60.0).then { |value| value % 1 == 0 ? value.to_i : value.round(2) }
    long = t("weather.confirm.#{minutes.positive? ? "ahead" : "behind"}", hours: hours)
    safe_join([ zone.now.strftime("%H:%M"), " · ", tag.span("#{minutes.positive? ? "+" : "−"}#{hours} h", class: "min-[360px]:hidden"), tag.span(long, class: "hidden min-[360px]:inline") ])
  end
end
