class VetVisitsController < ApplicationController
  include ConfirmedEmailRequired
  MAX_NEW_MEMBERS_PER_SAVE = 10
  KNOWN_VETS = 5

  helper_method :known_vets

  before_action :require_authentication
  before_action :set_pet
  before_action :set_visible_vet_visits, only: %i[index batch_update]
  before_action :set_vet_visit, only: %i[show edit update destroy]
  before_action :verify_access!, only: %i[show edit update destroy]
  before_action :verify_owner!, only: %i[new create destroy]
  # Sharing with someone new needs a confirmed address; saving without new people doesn't.
  before_action :require_confirmed_email, only: %i[create update], if: -> { new_member_emails.any? }
  # Sharing a visit by email tells the owner which addresses have an account (only
  # those can be added, and the form lists them), so new addresses can't be tried
  # in bulk: 20 saves an hour that add someone new, 10 new addresses per save.
  # People this cat's visits are already shared with don't count.
  rate_limit to: 20, within: 1.hour, only: %i[create update], by: -> { Current.user.id }, if: -> { new_member_emails.any? },
             with: -> { redirect_to pet_vet_visits_path(@pet), alert: t("vet_visits.alert_rate_limit") }

  def index
  end

  # A visit has no page of its own: the list shows all of it. Its address still gets
  # opened, by old bookmarks and by the language links after an edit that didn't save.
  def show
    redirect_to pet_vet_visits_path(@pet)
  end

  def new
    @vet_visit = @pet.vet_visits.build
  end

  def create
    @vet_visit = @pet.vet_visits.build(vet_visit_params)

    if @vet_visit.save
      sync_members
      redirect_to pet_vet_visits_path(@pet), notice: t(".notice")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @vet_visit.update(@pet.owner == Current.user ? vet_visit_params : member_vet_visit_params)
      sync_members if @pet.owner == Current.user # Only owner can modify members
      redirect_to pet_vet_visits_path(@pet), notice: t(".notice")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def batch_update
    visits_data = params[:vet_visits] || {}
    @errors = []

    ActiveRecord::Base.transaction do
      visits_data.each do |visit_id, visit_params|
        visit = @pet.vet_visits.find_by(id: visit_id)
        unless visit
          @errors << t("vet_visits.not_found", default: "Vet visit not found")
          raise ActiveRecord::Rollback
        end

        unless @pet.owner == Current.user || visit.members.include?(Current.user)
          @errors << t("vet_visits.unauthorized")
          raise ActiveRecord::Rollback
        end

        permitted = if @pet.owner == Current.user
                      visit_params.permit(:question, :answer, :visit_date, :vet_name, :consultation_time, :waiting_time, :purpose)
        else
                      visit_params.permit(:answer)
        end

        unless visit.update(permitted)
          @errors += visit.errors.full_messages.map { |msg| "#{visit.visit_date}: #{msg}" }
          raise ActiveRecord::Rollback
        end
      end
    end

    if @errors.empty?
      redirect_to pet_vet_visits_path(@pet), notice: t(".notice", default: "All changes saved successfully!")
    else
      flash.now[:alert] = @errors.uniq.join(", ")
      render :index, status: :unprocessable_entity
    end
  end

  def destroy
    @vet_visit.destroy
    redirect_to pet_vet_visits_path(@pet), notice: t(".notice")
  end

  private

  # The form's vet choices: the vets on the owner's cats' visits, most recent first,
  # as [[name, last visit date], ...].
  def known_vets
    @known_vets ||= VetVisit.where(pet_id: Pet.owned_by(Current.user).select(:id)).where.not(vet_name: [ nil, "" ])
                            .group(:vet_name).maximum(:visit_date)
                            .sort_by { |_name, date| date }.reverse.first(KNOWN_VETS)
  end

  # A pet or visit that doesn't exist gets the same answer as one the user may
  # not see, so ids can't be tried to learn which exist.
  def set_pet
    @pet = Pet.find_by(id: params[:pet_id])
    not_yours unless @pet
  end

  def set_vet_visit
    @vet_visit = @pet.vet_visits.find_by(id: params[:id])
    not_yours unless @vet_visit
  end

  def not_yours
    redirect_to pets_path, alert: t("vet_visits.unauthorized")
  end

  # The list pages (index, and batch_update when it shows the list again): every
  # visit for the owner, the shared ones for a member. Anyone else is turned away
  # before the page, which names the pet, is rendered.
  def set_visible_vet_visits
    visits = @pet.vet_visits.order(visit_date: :desc)
    return @vet_visits = visits if @pet.owner == Current.user

    @vet_visits = visits.joins(:vet_visit_members).where(vet_visit_members: { user_id: Current.user.id })
    redirect_to pets_path, alert: t("vet_visits.unauthorized") if @vet_visits.empty?
  end

  def verify_access!
    unless @pet.owner == Current.user || @vet_visit.members.include?(Current.user)
      redirect_to pets_path, alert: t("vet_visits.unauthorized")
    end
  end

  def verify_owner!
    unless @pet.owner == Current.user
      redirect_to pets_path, alert: t("vet_visits.unauthorized_owner")
    end
  end

  def vet_visit_params
    params.expect(vet_visit: [ :question, :answer, :visit_date, :answered_date, :vet_name, :consultation_time, :waiting_time, :purpose, { member_emails: [] } ])
  end

  # Members may only answer. Visit details sync to every visit on the same date,
  # including ones not shared with the member, so they stay owner-only.
  def member_vet_visit_params
    params.expect(vet_visit: [ :answer ])
  end

  def member_emails
    Array(params.dig(:vet_visit, :member_emails)).map { |email| User.normalize_value_for(:email_address, email.to_s) }.reject(&:blank?).uniq
  end

  # Addresses not yet sharing any of this cat's visits: the ones whose lookup says something new.
  def new_member_emails
    @new_member_emails ||= begin
      known = User.where(id: VetVisitMember.where(vet_visit_id: @pet.vet_visits.select(:id)).select(:user_id)).pluck(:email_address)
      member_emails.reject { |email| known.include?(email) }
    end
  end

  def sync_members
    emails = member_emails - new_member_emails.drop(MAX_NEW_MEMBERS_PER_SAVE)

    # Only confirmed addresses: an account opened with someone else's address
    # doesn't receive what the owner meant for that person (F24).
    users = User.email_confirmed.where(email_address: emails)

    missing_emails = emails - users.map(&:email_address)
    if missing_emails.any?
      flash[:alert] = t("vet_visits.emails_not_found", emails: missing_emails.join(", "))
    end

    @vet_visit.members = users
  end
end
