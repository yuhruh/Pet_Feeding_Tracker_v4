class HealthChecksController < ApplicationController
  include PetAccess
  # Each extraction holds a server thread while Gemini reads the images, so one
  # at a time per person, and never all of Puma's threads at once.
  rate_limit to: 5, within: 1.minute, only: :extract_data, by: -> { Current.user&.id || request.remote_ip },
             with: -> { render_json_error(t("services.gemini_ocr.rate_limited"), status: :too_many_requests) }
  before_action :set_pet
  protect_demo_account only: :bulk_delete
  before_action :set_health_check, only: %i[ show edit update destroy ]
  before_action :set_current_date


  # GET /health_checks or /health_checks.json
  def index
    # @health_checks = HealthCheck.all
    health_checks = @pet.health_checks
    adapter_type = Rails.configuration.database_configuration[Rails.env]["adapter"]
    order_sql = if adapter_type == "sqlite3"
      "exam_date DESC"
    else
      "exam_date DESC"
    end
    @health_checks = health_checks.order(order_sql)
  end

  def extract_data
    file_paths = Array(params[:files]).grep(ActionDispatch::Http::UploadedFile).map(&:path)
    # Too many, too large or not an image: reject before anything is sent to Gemini.
    if (upload_error = GeminiOcrService.upload_error(file_paths))
      render_json_error(upload_error, status: :unprocessable_entity)
    else
      result = nil
      ran = ConcurrencyLimit.within("gemini_ocr/user/#{Current.user.id}" => 1, "gemini_ocr/all" => extractions_at_once) do
        result = GeminiOcrService.new(file_paths, Current.user).call
      end
      return render_json_error(t("services.gemini_ocr.busy"), status: :too_many_requests) unless ran

      # The service reports a missing key, quota or Gemini failure as { error: }; don't send that as a success.
      if (error = result[:error] || result["error"])
        render_json_error(error, status: :unprocessable_entity)
      else
        render json: result
      end
    end
  end

  # GET /health_checks/1 or /health_checks/1.json
  def show
    @health_checks = @pet.health_checks
  end

  # GET /health_checks/new
  def new
    # @health_check = HealthCheck.new
    @health_check = @pet.health_checks.build
  end

  # GET /health_checks/1/edit
  def edit
  end

  # POST /health_checks or /health_checks.json
  def create
    # @health_check = HealthCheck.new(health_check_params)
    @health_check = @pet.health_checks.build(health_check_params)

    respond_to do |format|
      if @health_check.save
        format.html { redirect_to pet_health_checks_path(@pet), notice: t(".notice") }
        format.json { render :show, status: :created, location: pet_health_checks_path(@pet) }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render_json_validation_errors(@health_check) }
      end
    end
  end

  # PATCH/PUT /health_checks/1 or /health_checks/1.json
  def update
    @health_check.assign_attributes(health_check_params)
    respond_to do |format|
      if @health_check.update(health_check_params)
        format.html { redirect_to pet_health_checks_path(@pet), notice: t(".notice"), status: :see_other }
        format.json { render :show, status: :ok, location: pet_health_checks_path(@pet) }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render_json_validation_errors(@health_check) }
      end
    end
  end

  # DELETE /health_checks/1 or /health_checks/1.json
  def destroy
    @health_check.destroy!

    respond_to do |format|
      format.html { redirect_to pet_health_checks_url(@pet), notice: t(".notice"), status: :see_other }
      format.json { head :no_content }
    end
  end

  def bulk_delete
    @pet.health_checks.where(id: params[:health_check_ids]).destroy_all
    respond_to do |format|
      format.html { redirect_to pet_health_checks_path(@pet), notice: t(".notice") }
      format.json { head :no_content }
    end
  end

  private
    # Leaves at least one Puma thread for everyone else's pages.
    def extractions_at_once
      [ ENV.fetch("RAILS_MAX_THREADS", 3).to_i - 1, 1 ].max
    end

    # Health records are the owner's only.
    def set_pet
      load_pet(params[:pet_id], :manage_health)
    end
    # Use callbacks to share common setup or constraints between actions.
    def set_health_check
      @health_check = @pet.health_checks.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        respond_to do |format|
          format.html { redirect_to pet_health_checks_url(@pet), alert: t("health_checks.not_found") }
          format.json { render_json_error(t("health_checks.not_found"), status: :not_found) }
          format.any { head :not_found }
        end
      # @health_check = HealthCheck.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def health_check_params
      params.require(:health_check).permit(:exam_date, :crea, :bun, :phos, :ca, :alb, :chol, :tp, :alt, :alkp, :ggt, :glu, :tbil, :amyl, :lipa, :na, :k, :cl, :rbc, :hct, :hgb, :mcv, :mch, :mchc, :rdw, :retic, :retic_hgb, :wbc, :neu, :lym, :mono, :eos, :baso, :plt, :mpv, :pct, :osm_cal, :fbnp, :glob, :fpl2, :felv, :fiv)
    end

    def set_current_date
      Time.zone = Current.user.timezone
      Date.current.strftime("%Y-%m-%d")
    end
end
