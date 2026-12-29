# How often the owner is reminded to weigh one pet, or not at all: the card on the
# pet's page (pets/_weigh_reminder, a Turbo frame).
class WeighRemindersController < ApplicationController
  include PetAccess

  before_action { load_pet(params[:pet_id], :manage_pet) }

  def update
    @pet.weigh_reminders = params[:enabled] == "1" if params.key?(:enabled)
    @pet.weigh_every_days = (params[:every] == "custom" ? params[:days] : params[:every]) if params.key?(:every)

    if @pet.save
      redirect_to pet_path(@pet), status: :see_other
    else
      render "pets/show", status: :unprocessable_entity
    end
  end
end
