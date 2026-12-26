# °C or °F for the household, and ✕ on the Trackers page's "Choose city" line. Owner only.
class HouseholdTemperaturesController < ApplicationController
  include OwnedHousehold

  protect_demo_account

  def update
    if @household.update(params.permit(:temperature_unit, :temperature_invite_hidden))
      Turbo::StreamsChannel.broadcast_refresh_later_to(@household)
    end
    redirect_back_or_to household_path, status: :see_other
  end
end
