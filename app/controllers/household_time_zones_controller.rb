# The household's time zone: the question a device on another clock gets (show), the one
# before a change by hand (confirm), switching
# (with the temperature city on a trip, alone from My household), Undo within a day, and
# closing the message about it. Owner only.
class HouseholdTimeZonesController < ApplicationController
  include OwnedHousehold
  include AnnouncesSettingChanges

  protect_demo_account

  def show
    trip = Trip.new(@household, params[:zone])
    pet = @household.pets.find_by(id: params[:pet_id]) || @household.pets.first
    render :show, locals: { trip: trip, pet: pet }, layout: false
  end

  def confirm
    zone, device = [ params[:zone], params[:device] ].map { |name| Trip.new(@household, name).zone }
    return head :not_found unless zone && device

    render "weather/confirm", layout: false, locals: { what: :time_zone, city: nil, zone: zone, device: device, household: @household, current: nil }
  end

  # trip: with the city of that time zone; city: with the one picked in the city pop-up.
  def update
    trip = Trip.new(@household, params[:zone])
    picked = City.from_token(params[:city])
    city = picked || (trip.city if params[:trip] && trip.zone)&.then { |found| saved(found) }
    change = TimeZoneChange.switch!(@household, params[:zone], city: city, first_city: picked.present?)
    announce(change) if change
    redirect_back_or_to household_path, status: :see_other
  end

  def destroy
    undo_and_announce(@household.time_zone_changes.find_by(id: params[:id]))
    redirect_back_or_to household_path, status: :see_other
  end

  def hide_notice
    @household.time_zone_changes.where(id: params[:id]).update_all(notice_hidden: true)
    redirect_back_or_to household_path, status: :see_other
  end

  private

  def saved(city) = city.persisted? ? city : City.from_token(city.token)
end
