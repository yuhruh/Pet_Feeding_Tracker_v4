class DryFoodsController < ApplicationController
  before_action :set_dry_food, only: %i[ show destroy restock archive unarchive ]
  protect_demo_account only: :destroy

  # GET /dry_foods or /dry_foods.json
  def index
    # The soonest to run out first; bags not fed from yet (no date) last. Archived
    # bags are listed under the cards (HTML only: the meal form reads the JSON).
    @dry_foods = Current.user.owned_dry_foods.in_storage.sort_by { |food| [ food.days_remaining ? 0 : 1, food.days_remaining || Date.new(9999), food.id ] }
    @archived = Current.user.owned_dry_foods.archived.order(archived_at: :desc, id: :desc)
    @zone = ActiveSupport::TimeZone[Current.user.timezone.to_s] || Time.zone
    @today = Time.current.in_time_zone(@zone).to_date
    respond_to do |format|
      format.html
      format.json { render json: @dry_foods }
    end
  end

  # GET /dry_foods/1.json, which the meal form reads. A bag has no page of its own:
  # its card on the list says everything.
  def show
    respond_to do |format|
      format.html { redirect_to dry_foods_path }
      format.json { render json: @dry_food }
    end
  end

  # GET /dry_foods/new
  def new
    @dry_food = DryFood.new
    @bought_before = Current.user.owned_dry_foods.archived.order(archived_at: :desc, id: :desc)
  end

  # POST /dry_foods or /dry_foods.json
  def create
    # Picked from "Bought before" and not changed: that archived bag is bought
    # again rather than added a second time.
    if (archived = bought_again)
      return redirect_to(dry_foods_path, notice: t(".bought_again")) if archived.restock(dry_food_params[:amount], 0)
    end

    # Into the user's own household, created with their first bag.
    @dry_food = Household.for_owner(Current.user).dry_foods.build(dry_food_params)

    respond_to do |format|
      if @dry_food.save
        format.html { redirect_to dry_foods_path, notice: t(".notice") }
        format.json { render :show, status: :created, location: dry_foods_path }
      else
        format.html do
          @bought_before = Current.user.owned_dry_foods.archived.order(archived_at: :desc, id: :desc)
          render :new, status: :unprocessable_entity
        end
        format.json { render_json_validation_errors(@dry_food) }
      end
    end
  end

  # DELETE /dry_foods/1 or /dry_foods/1.json
  def destroy
    @dry_food.destroy!

    respond_to do |format|
      format.html { redirect_to dry_foods_path, notice: t(".notice"), status: :see_other }
      format.json { head :no_content }
    end
  end

  # GET shows the form, with the food still in the old bag as an estimate;
  # PATCH starts the new bag, keeping what the form says is left in the old one.
  def restock
    return unless request.patch?

    restock = params.require(:dry_food).permit(:amount, :carried_over_amount)
    if @dry_food.restock(restock[:amount], restock[:carried_over_amount])
      redirect_to dry_foods_path, notice: t(".notice")
    else
      render :restock, status: :unprocessable_entity
    end
  end

  # Takes a finished bag off the storage cards; the strip offers to undo it.
  def archive
    @dry_food.archive!
    flash[:undo] = { "path" => unarchive_dry_food_path(@dry_food) }
    redirect_to dry_foods_path, notice: t(".notice", name: "#{@dry_food.brand} · #{@dry_food.description}"), status: :see_other
  end

  # Undo of an archive: back on the cards as it was, nothing restocked.
  def unarchive
    @dry_food.unarchive!
    redirect_to dry_foods_path, notice: t(".notice", name: "#{@dry_food.brand} · #{@dry_food.description}"), status: :see_other
  end

  private
    # The archived bag the Add bag form was filled from, if its type, brand and food weren't changed.
    def bought_again
      id = params.dig(:dry_food, :bought_again_id).presence or return
      bag = Current.user.owned_dry_foods.archived.find_by(id: id) or return
      wanted = dry_food_params
      bag if bag.food_type == wanted[:food_type] && bag.brand == wanted[:brand].to_s.strip && bag.description == wanted[:description].to_s.strip
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_dry_food
      @dry_food = Current.user.owned_dry_foods.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      respond_to do |format|
        format.html do
          flash[:alert] = t("dry_foods.not_found")
          redirect_to dry_foods_path
        end
        format.json { render_json_error(t("dry_foods.not_found"), status: :not_found) }
      end
    end

    # Only allow a list of trusted parameters through.
    def dry_food_params
      params.require(:dry_food).permit(:brand, :food_type, :description, :amount, :used_amount)
    end
end
