class TrackersController < ApplicationController
  include TrackersCalculable
  include PetAccess
  # Imports parse a whole CSV file inside the request, so limit them per user.
  rate_limit to: 5, within: 10.minutes, only: :import, by: -> { Current.user.id },
             with: -> { redirect_to pet_trackers_url(params[:pet_id]), alert: t("trackers.import.alert_rate_limit") }
  # The cat's litter observations shown under its records.
  LITTER_HISTORY = 30.days

  before_action :set_pet
  protect_demo_account only: :bulk_delete
  before_action :set_tracker, only: %i[ show edit update destroy ]
  before_action :set_current_date, :set_current_time
  before_action :set_wet_food_choices, only: %i[ new create ]

  def import
    file = params[:file]
    if file.blank? || file.content_type != "text/csv"
      return redirect_to pet_trackers_path(@pet, page: params[:page], per_page: params[:per_page]), alert: t(".import.alert")
    end

    importer = CsvImportTrackersService.new(@pet, Current.user)
    if importer.call(file)
      redirect_to pet_trackers_path(@pet, page: params[:page], per_page: params[:per_page]), notice: t(".import.notice", petname: @pet.petname.capitalize)
    else
      redirect_to pet_trackers_path(@pet, page: params[:page], per_page: params[:per_page]), alert: importer.errors.join(", ")
    end
  end

  # GET /trackers or /trackers.json
  def index
    # Use the shared calculation logic from TrackersCalculable concern. The text
    # search narrows the chart too, so a viewer (charts only) gets just the date
    # range: otherwise the chart would answer "does that day's note contain …?".
    filters = household_policy.can?(:view_trackers) ? params : params.except(*TEXT_FILTERS)
    result = calculate_tracker_data(@pet, filters, Current.user, care: true)

    @all_trackers = result[:all_trackers]
    @data = result[:chart_data]
    @min_weight = result[:min_weight]
    @max_weight = result[:max_weight]
    @min_date = result[:min_date]
    @max_date = result[:max_date]
    @dry_properties = result[:dry_properties]
    @wet_properties = result[:wet_properties]
    @care = result[:care]

    page = params[:page].blank? ? 1 : params[:page]
    per_page = remember_per_page
    # Unfinished rows first, then newest date, then latest feed time on the user's clock.
    order_sql = "CASE WHEN come_back_to_eat = '' OR left_amount IS NULL THEN 0 ELSE 1 END ASC, date DESC, #{Tracker.local_feed_time_sql(Current.user.timezone)} DESC"
    @trackers = @all_trackers.reorder(Arel.sql(order_sql)).paginate(page: page, per_page: per_page)

    respond_to do |format|
      format.html do
        @litter_observations = @pet.care_events.kept.litter.where(occurred_at: LITTER_HISTORY.ago..)
                                   .includes(:actor, :care_spot).order(occurred_at: :desc)
      end
      format.csv do
        # Sort in Ruby using local time strings to avoid UTC-offset ordering issues
        # Use safe navigation or default value for strftime to prevent nil error
        timezone = Current.user.timezone
        sorted_trackers = @all_trackers.to_a.sort_by { |t| [ t.date, t.feed_time&.in_time_zone(timezone)&.strftime("%H:%M") || "00:00" ] }
        send_data Tracker.to_csv(sorted_trackers, timezone), filename: "#{@pet.petname.capitalize}-trackers#{"-filtered" if helpers.tracker_filter_params.any?}-#{Date.today}.csv", type: "text/csv"
      end
    end
  end

  # GET /trackers/1 or /trackers/1.json
  def show
    respond_to do |format|
      format.html
      format.json { render json: @tracker }
    end
  end

  # GET /trackers/new
  def new
    # @tracker = Tracker.new
    @tracker = @pet.trackers.build
    prefill_from_care_event
  end

  # GET /trackers/1/edit
  def edit
  end

  # POST /trackers or /trackers.json
  def create
    # @tracker = Tracker.new(tracker_params)
    @tracker = @pet.trackers.build(tracker_params)
    @tracker.dry_food_id = nil if params[:tracker][:dry_food_id].blank?
    @care_event = unlinked_care_event
    # The bag's last feeding, whose leftover the new one tops up or replaces.
    # Found before the new feeding becomes the newest.
    @last_feeding = last_bag_feeding

    respond_to do |format|
      if save_tracker
        @care_event&.update_columns(tracker_id: @tracker.id, updated_at: Time.current)
        format.html { redirect_to pet_trackers_path(@pet, page: params[:tracker][:page], per_page: session[:per_page]), notice: t(".create.notice") }
        format.json { render :show, status: :created, location: pet_trackers_path }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render_json_validation_errors(@tracker) }
      end
    end
  end

  # PATCH/PUT /trackers/1 or /trackers/1.json
  def update
    # @tracker.update!(params.expect(tracker: [ :amount, :left_amount, :hungry, :come_back_to_eat, :love ]))
    @tracker.assign_attributes(tracker_params)
    @tracker.dry_food_id = nil if params[:tracker][:dry_food_id].blank?
    if @tracker.left_amount.blank?
      @tracker.total_ate_amount = nil
    else
      @tracker.total_ate_amount = @tracker.amount.to_f - @tracker.left_amount.to_f
    end
    @tracker.frequency = calculate_frequency(@tracker.come_back_to_eat)
    if @tracker.hungry.present? && @tracker.love.present?
      result_parts = [ Tracker.hungries[@tracker.hungry.to_sym][0], @tracker.love[0] ]
      @tracker.result = result_parts.join(" - ")
      @tracker.favorite_score = calculate_favorite(result_parts)
    else
      @tracker.result = nil
      @tracker.favorite_score = 0
    end

    respond_to do |format|
      if @tracker.save
        format.html { redirect_to pet_trackers_path(@pet, page: params[:tracker][:page], per_page: session[:per_page]), notice: t(".update.notice"), status: :see_other }
        format.json { render :show, status: :ok, location: [ @pet, :trackers ] }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render_json_validation_errors(@tracker) }
      end
    end
  end

  # DELETE /trackers/1 or /trackers/1.json
  def destroy
    @tracker.destroy!

    respond_to do |format|
      format.html { redirect_to pet_trackers_path(@pet, page: params[:page], per_page: session[:per_page]), notice: t(".destroy.notice"), status: :see_other }
      format.json { head :no_content }
    end
  end

  def favorite_food
    all_favorite_foods = @pet.favorite_foods(food_type: params[:food_type])

    require "will_paginate/array"
    per_page = remember_per_page
    @favorite_foods = all_favorite_foods.paginate(page: params[:page], per_page: per_page)


    # trackers = trackers.order(favorite_score: :desc)

    # unique_foods = trackers.each_with_object({}) do |tracker, hash|
    #   normalized_description = tracker.description.to_s.gsub(/\s*[xX]\d+\z/, "").strip
    #   key = [ tracker.brand, normalized_description ]
    #   hash[key] ||= tracker
    # end.values

    # require "will_paginate/array"
    # @favorite_foods = unique_foods.paginate(page: params[:page], per_page: params[:per_page] || 10)

    respond_to do |format|
      format.html
      format.json do
       render json: all_favorite_foods
      end
    end
  end

  def bulk_delete
    @pet.trackers.where(id: params[:tracker_ids]).destroy_all
    respond_to do |format|
      format.html { redirect_to pet_trackers_path(@pet, page: params[:page], per_page: params[:per_page]), notice: t(".bulk_delete.notice") }
      format.json { head :no_content }
    end
  end

  private
    # What each action needs: a caregiver reads the list, a viewer only the charts,
    # and only the owner adds, changes, imports or exports.
    READ_PERMISSIONS = { index: :view_charts, show: :view_trackers, favorite_food: :view_trackers }.freeze

    def set_pet
      permission = READ_PERMISSIONS.fetch(action_name.to_sym, :manage_trackers)
      # respond_to serves the first format in Accept that it has, so check every
      # one asked for: "application/json, text/csv" still gets the CSV.
      permission = :export_trackers if action_name == "index" && request.formats.any?(&:csv?)
      load_pet(params[:pet_id], permission)
    end
    # The household's past wet foods by brand, offered as brand and description choices.
    def set_wet_food_choices
      @wet_food_choices = WetFoodChoices.new(@pet).by_brand
    end

    # A per page from the list's own choices, kept for later visits; anything
    # else (0, -1, "abc" from a link) is ignored rather than breaking the list.
    def remember_per_page
      chosen = params[:per_page].to_s.to_i
      session[:per_page] = chosen if PER_PAGE_CHOICES.include?(chosen)
      PER_PAGE_CHOICES.include?(session[:per_page].to_i) ? session[:per_page].to_i : 10
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_tracker
      # @tracker = Tracker.find(params.expect(:id))
      @tracker = @pet.trackers.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        respond_to do |format|
          format.html { redirect_to pet_trackers_path(@pet), alert: t("trackers.set_tracker.alert") }
          format.json { render_json_error(t("trackers.set_tracker.alert"), status: :not_found) }
          format.any { head :not_found }
        end
    end

    # "Add to trackers" from a feeding on the Today page: the tracker form starts
    # with that feeding's time and details.
    def prefill_from_care_event
      @care_event = unlinked_care_event
      return unless @care_event

      details = @care_event.details
      local = @care_event.occurred_at.in_time_zone(Current.user.timezone)
      @prefill_date, @prefill_time = local.strftime("%Y-%m-%d"), local.strftime("%H:%M")
      @tracker.assign_attributes(food_type: details["food_type"].presence_in(Tracker.food_types.keys), brand: details["brand"],
                                 description: details["description"], amount: details["amount_g"],
                                 dry_food_id: @pet.household.dry_foods.find_by(id: details["dry_food_id"])&.id)
    end

    def last_bag_feeding
      return unless @tracker.kibble? || @tracker.freeze_dried?

      @pet.household.dry_foods.find_by(id: @tracker.dry_food_id)&.newest_feeding_for(@pet)
    end

    # Saves the new feeding together with what the form says about the last one:
    # the leftover still in the bowl, if it was never recorded, and whether it was
    # thrown away rather than topped up, so the bag counts it in full. The
    # feedings' after_commit then recounts the bag.
    def save_tracker
      return false unless record_last_leftover

      Tracker.transaction do
        raise ActiveRecord::Rollback unless @tracker.save

        @last_feeding.save! if @last_feeding&.changed?
        @last_feeding&.update_column(:leftover_discarded, true) if params[:discard_bowl_leftover] == "1"
      end
      @tracker.persisted?
    end

    # The last feeding's leftover entered on the new-feeding form, as the edit
    # form would record it. A leftover already recorded is kept.
    def record_last_leftover
      left = params[:last_feeding_left_amount]
      return true if left.blank? || @last_feeding.nil? || @last_feeding.left_amount.present?

      @last_feeding.left_amount = left
      @last_feeding.total_ate_amount = @last_feeding.amount.to_f - @last_feeding.left_amount.to_f
      if @last_feeding.hungry.present? && @last_feeding.love.present?
        result_parts = [ Tracker.hungries[@last_feeding.hungry.to_sym][0], @last_feeding.love[0] ]
        @last_feeding.favorite_score = calculate_favorite(result_parts, @last_feeding)
      end
      return true if @last_feeding.valid? && @last_feeding.left_amount >= 0

      @tracker.valid?
      @tracker.errors.add(:base, t("trackers.create.invalid_last_leftover", amount: @last_feeding.amount))
      false
    end

    # Once the tracker is saved, the feeding is shown once, as this tracker's.
    def unlinked_care_event
      @pet.care_events.kept.fed.find_by(id: params[:care_event_id], tracker_id: nil) if params[:care_event_id].present?
    end

    def set_current_time
      Time.zone = Current.user.timezone
      Time.current.strftime("%H:%M")
    end

    def set_current_date
      Time.zone = Current.user.timezone
      Date.current.strftime("%Y-%m-%d")
    end

    # Only allow a list of trusted parameters through.
    def tracker_params
      params.expect(tracker: [ :date, :feed_time, :come_back_to_eat, :food_type, :brand, :description, :hungry, :amount, :left_amount, :love, :total_ate_amount, :frequency, :result, :favorite_score, :note, :weight, :dry_food_id, :leftover_discarded ])
    end

    def calculate_frequency(time_string)
      time_string == "-" ? 0 : time_string.split(", ").count
    end

    def calculate_favorite(arr, tracker = @tracker)
      hungry = { "💖": 10, "🔺": 5, "❌": 0 }
      love = { "💕": 15,  "🔺": 5, "❌": 0 }

      hungry_score = hungry[arr[0].to_sym]
      love_score = arr[1] ? love[arr[1].to_sym] : 0
      left_amount = tracker.left_amount || 0
      left_amount_score = left_amount < (tracker.amount) / 4 ? 15 : 8
      frequent_score = tracker.frequency.to_i * 2

      hungry_score.to_i + love_score.to_i + left_amount_score + frequent_score
    end
end
