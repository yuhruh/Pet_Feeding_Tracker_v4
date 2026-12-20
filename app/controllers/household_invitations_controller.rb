# The owner invites a caregiver by email, or cancels a pending invitation.
class HouseholdInvitationsController < ApplicationController
  include OwnedHousehold
  include ConfirmedEmailRequired
  before_action :require_confirmed_email, only: :create
  protect_demo_account only: :create

  # Each invitation is an email from the app's one Gmail account, whose daily
  # quota password resets and reminders need too: limits per person, per day,
  # and for everyone together.
  rate_limit to: 20, within: 1.hour, only: :create, by: -> { Current.user.id },
             with: -> { redirect_to household_path, alert: t("household_invitations.create.rate_limited") }
  rate_limit to: 40, within: 1.day, only: :create, name: "daily", by: -> { Current.user.id },
             with: -> { redirect_to household_path, alert: t("household_invitations.create.rate_limited") }
  rate_limit to: 150, within: 1.day, only: :create, name: "everyone", by: -> { "all" },
             with: -> { redirect_to household_path, alert: t("household_invitations.create.rate_limited") }

  def create
    email = params[:email].to_s
    # A new invitation replaces an earlier one to the same address.
    @household.invitations.pending.where(email: email.strip.downcase).update_all(expires_at: Time.current)
    invitation = @household.invitations.new(email: email, invited_by: Current.user)

    if invitation.save
      HouseholdMailer.with(invitation: invitation, token: invitation.token, locale: I18n.locale.to_s).invitation.deliver_later
      redirect_to back_path, notice: t(".notice", email: invitation.email)
    else
      redirect_to back_path, alert: invitation.errors.map(&:message).to_sentence
    end
  end

  def destroy
    @household.invitations.pending.find(params[:id]).update!(expires_at: Time.current)
    redirect_to back_path, notice: t(".notice"), status: :see_other
  end

  private

  # Invitations sent or cancelled on the hand-over page go back there.
  def back_path
    params[:from] == "hand_over" ? new_household_ownership_transfer_path : household_path
  end
end
