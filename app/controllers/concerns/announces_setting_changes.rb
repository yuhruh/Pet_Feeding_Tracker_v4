# After a change of city or time zone: the pop-up saying what changed (weather/_changed), and
# after Undo, what is back. Unit changes are only said in the green message (weather/_notice).
module AnnouncesSettingChanges
  extend ActiveSupport::Concern

  private

  def announce(record)
    flash[:setting_changed] = SettingChange.new(record).flash_data
  end

  # Undoes a change that still can be, and says what is back.
  def undo_and_announce(record)
    return unless record&.undoable?

    kind = SettingChange.new(record).kind
    record.is_a?(TimeZoneChange) ? record.undo! : record.destroy!
    @household.reload
    city = @household.current_city_choice&.city&.display_name
    zone = Trip.zone_name(@household.time_zone.tzinfo.name)
    flash[:setting_undone] = case kind
    when :time_zone then t("weather.changed.back_to_time", zone: zone)
    when :both then t("weather.changed.back_to_both", city: city, zone: zone)
    else city ? t("weather.changed.back_to_city", city: city) : t("weather.changed.no_city")
    end
  end
end
