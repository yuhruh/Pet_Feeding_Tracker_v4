require "test_helper"

# With no members yet, My household shows one "Hand the household over" row that opens a
# page explaining the steps, with an invitation form that comes back to that page.
class HandOverPageTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @household = households(:one)
    @household.memberships.destroy_all
    log_in_as(@owner)
  end

  def add_member
    mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                       password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: mom, role: :caregiver)
  end

  test "with no members, Ownership is one row to the hand-over page" do
    get household_url(**L)

    assert_select "#transfer a[href='#{new_household_ownership_transfer_path(**L)}']", text: /Hand the household over/
    assert_select "#transfer form", count: 0
    assert_select "#transfer select", count: 0
  end

  test "with a member, Ownership keeps the offer form and the delete option" do
    add_member
    get household_url(**L)

    assert_select "#transfer select[name=to_user_id]"
    assert_select "#transfer form[action='#{users_path(**L)}']"
    assert_select "a[href='#{new_household_ownership_transfer_path(**L)}']", count: 0
  end

  test "the hand-over page explains the steps and invites from there" do
    get new_household_ownership_transfer_url(**L)

    assert_response :success
    assert_select "h1", text: /Hand the household over/
    assert_select "#hand_over_steps li", count: 3
    assert_select "#hand_over_steps li[aria-current=step]", count: 1
    assert_select "#invite form[action='#{household_invitations_path(**L)}'] input[name=from][value=hand_over]"
    assert_select "a[href='#{household_path(anchor: "transfer", **L)}']"
    assert_select "a[href='#{users_path(**L)}']"
  end

  test "an invitation sent or cancelled from the hand-over page comes back to it" do
    assert_enqueued_emails(1) do
      post household_invitations_url(**L), params: { email: "mom@example.com", from: "hand_over" }
    end
    assert_redirected_to new_household_ownership_transfer_url(**L)

    follow_redirect!
    assert_select "#pending_invitations li", text: /mom@example.com/
    invitation = @household.invitations.pending.sole

    delete household_invitation_url(invitation, **L), params: { from: "hand_over" }
    assert_redirected_to new_household_ownership_transfer_url(**L)
    assert_empty @household.invitations.pending
  end

  test "an invitation from My household still goes back to My household" do
    post household_invitations_url(**L), params: { email: "mom@example.com" }
    assert_redirected_to household_url(**L)
  end

  test "once someone has joined, the hand-over page sends you to the offer form" do
    add_member
    get new_household_ownership_transfer_url(**L)

    assert_redirected_to household_url(anchor: "transfer", **L)
  end

  test "a caregiver who owns no household can't open it" do
    log_in_as(add_member.user)
    get new_household_ownership_transfer_url(**L)

    assert_redirected_to new_pet_url(**L)
  end
end
