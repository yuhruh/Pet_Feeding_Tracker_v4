# The household's time zone: the question a device on another clock gets (show), switching
# (with the temperature city on a trip, alone from My household), Undo within a day, and
# closing the message about it. Owner only.
class HouseholdTimeZonesController < ApplicationController
  include OwnedHousehold

  protect_demo_account

  def show
    trip = Trip.new(@household, params[:zone])
    pet = @household.pets.find_by(id: params[:pet_id]) || @household.pets.first
    render :show, locals: { trip: trip, pet: pet }, layout: false
  end

  def update
    trip = Trip.new(@household, params[:zone])
    TimeZoneChange.switch!(@household, params[:zone], city: (trip.city if params[:trip] && trip.zone)&.then { |city| saved(city) })
    redirect_back_or_to household_path, status: :see_other
  end

  def destroy
    @household.time_zone_changes.find_by(id: params[:id])&.undo!
    redirect_back_or_to household_path, status: :see_other
  end

  def hide_notice
    @household.time_zone_changes.where(id: params[:id]).update_all(notice_hidden: true)
    redirect_back_or_to household_path, status: :see_other
  end

  private

  def saved(city) = city.persisted? ? city : City.from_token(city.token)
end
