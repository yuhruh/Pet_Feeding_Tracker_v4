# The owner's litter boxes and water spots: add, rename, bowl or fountain, reminders,
# reorder, remove. Each spot has its own page (edit); the household page lists them.
# Removing archives a spot, so past records keep its name.
class CareSpotsController < ApplicationController
  include OwnedHousehold

  before_action :set_spot, only: %i[edit update move destroy]

  def new
    @spot = @household.care_spots.new(kind: params[:kind].presence_in(CareSpot.kinds.keys) || "litter_box")
  end

  def edit
    @position = @household.care_spots.active.ids.index(@spot.id)
    @spot_count = @household.care_spots.active.count
  end

  def create
    spot = @household.care_spots.new(spot_params)
    spot.position = @household.care_spots.maximum(:position).to_i + 1
    if spot.save
      redirect_to household_path(anchor: "care_spots"), notice: t(".notice", name: helpers.care_spot_name(spot))
    else
      @spot = spot
      render :new, status: :unprocessable_entity
    end
  end

  def update
    attributes = spot_params
    # A litter box stays a litter box; a water spot can be a bowl or a fountain.
    attributes.delete(:kind) if @spot.litter_box? || attributes[:kind] == "litter_box"
    unless @spot.update(attributes)
      return redirect_to edit_household_care_spot_path(@spot), alert: @spot.errors.map(&:message).to_sentence
    end

    # Reminder intervals per job (checkpoint H), after a change of kind.
    failed = CareRoutine.apply(@spot, routine_params, today: Time.current.in_time_zone(@household.time_zone).to_date)
    if failed.empty?
      redirect_to household_path(anchor: "care_spots"), notice: t(".notice")
    else
      redirect_to edit_household_care_spot_path(@spot), alert: failed.flat_map { |routine| routine.errors.map(&:message) }.uniq.to_sentence
    end
  end

  def move
    spots = @household.care_spots.active.to_a
    index = spots.index(@spot)
    target = params[:direction] == "up" ? index - 1 : index + 1
    if target.between?(0, spots.size - 1)
      spots[index], spots[target] = spots[target], spots[index]
      spots.each_with_index { |spot, position| spot.update_column(:position, position) }
    end
    # Back to the spot's page, where the move buttons are.
    redirect_to edit_household_care_spot_path(@spot), status: :see_other
  end

  def destroy
    @spot.update!(archived_at: Time.current)
    redirect_to household_path(anchor: "care_spots"), notice: t(".notice", name: helpers.care_spot_name(@spot)), status: :see_other
  end

  private

  def set_spot
    @spot = @household.care_spots.active.find(params[:id])
  end

  def spot_params
    params.expect(care_spot: [ :name, :kind ])
  end

  def routine_params
    actions = CareEvent::SPOT_ACTIONS.values.flatten.uniq
    params.fetch(:routines, {}).permit(*actions.map { |action| { action => [ :every, :amount, :unit, { times: [] } ] } }).to_h
  end
end
