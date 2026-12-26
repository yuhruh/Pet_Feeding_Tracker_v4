# The city a household's temperatures are for: the pop-up's list and search (show), the
# question about a place on another clock (confirm), choosing one, Undo within a day, and
# closing the message about it. Owner only.
class HouseholdCitiesController < ApplicationController
  include OwnedHousehold
  include AnnouncesSettingChanges

  protect_demo_account only: %i[confirm update destroy hide_notice]
  rate_limit to: 60, within: 10.minutes, only: :show, by: -> { Current.user.id },
             with: -> { render :show, locals: { search: nil }, layout: false, status: :too_many_requests }

  def show
    search = CitySearch.new(params[:q], @household.time_zone.tzinfo.name)
    render :show, locals: { search: search }, layout: false
  end

  def confirm
    city = City.from_token(params[:city])
    device = Trip.new(@household, params[:device]).zone
    return head :not_found unless city && device

    render "weather/confirm", layout: false, locals: {
      what: :city, city: city, zone: ActiveSupport::TimeZone[city.time_zone], device: device, household: @household, current: @household.current_city_choice&.city
    }
  end

  def update
    city = City.from_token(params[:city])
    return redirect_back_or_to(household_path, alert: t(".not_found"), status: :see_other) unless city

    current = @household.current_city_choice
    # Going back to the old city within a day is an Undo: no day is left with the wrong one.
    if current&.undoable? && current.replaced&.city_id == city.id
      undo_and_announce(current)
    elsif current&.city_id != city.id
      announce(HouseholdCity.choose!(@household, city))
    end
    redirect_back_or_to household_path, status: :see_other
  end

  def destroy
    undo_and_announce(@household.household_cities.find_by(id: params[:id]))
    redirect_back_or_to household_path, status: :see_other
  end

  def hide_notice
    @household.household_cities.where(id: params[:id]).update_all(notice_hidden: true)
    redirect_back_or_to household_path, status: :see_other
  end
end
