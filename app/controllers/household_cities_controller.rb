# The city a household's temperatures are for: the pop-up's list and search (show),
# choosing one, Undo within a day, and closing the message about it. Owner only.
class HouseholdCitiesController < ApplicationController
  include OwnedHousehold

  protect_demo_account only: %i[update destroy hide_notice]
  rate_limit to: 60, within: 10.minutes, only: :show, by: -> { Current.user.id },
             with: -> { render :show, locals: { search: nil }, layout: false, status: :too_many_requests }

  def show
    search = CitySearch.new(params[:q], @household.time_zone.tzinfo.name)
    render :show, locals: { search: search }, layout: false
  end

  def update
    city = City.from_token(params[:city])
    return redirect_back_or_to(household_path, alert: t(".not_found"), status: :see_other) unless city

    HouseholdCity.choose!(@household, city)
    redirect_back_or_to household_path, status: :see_other
  end

  def destroy
    choice = @household.household_cities.find_by(id: params[:id])
    choice.destroy! if choice&.undoable?
    redirect_back_or_to household_path, status: :see_other
  end

  def hide_notice
    @household.household_cities.where(id: params[:id]).update_all(notice_hidden: true)
    redirect_back_or_to household_path, status: :see_other
  end
end
