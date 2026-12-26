# °C or °F for the household (said in a green message with Undo), and ✕ on the Trackers page's "Choose city" line. Owner only.
class HouseholdTemperaturesController < ApplicationController
  include OwnedHousehold

  protect_demo_account

  def update
    before = unit
    if @household.update(params.permit(:temperature_unit, :temperature_invite_hidden))
      flash[:unit_changed] = { "from" => before, "to" => unit } if unit != before
      Turbo::StreamsChannel.broadcast_refresh_later_to(@household)
    end
    redirect_back_or_to household_path, status: :see_other
  end

  private

  def unit = @household.fahrenheit? ? "F" : "C"
end
