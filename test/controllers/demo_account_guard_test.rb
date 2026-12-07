require "test_helper"

# The shared demo account (User#demo?) is published with its password. Visitors
# can try the app, but nothing that locks out or empties it for the next one.
class DemoAccountGuardTest < ActionDispatch::IntegrationTest
  setup do
    @demo = User.create!(username: "Demo", email_address: User::DEMO_EMAIL, password: "password123", timezone: "Asia/Taipei")
    @household = Household.for_owner(@demo)
    @pet = @household.pets.create!(petname: "Mochi", gender: "♀️ Female", birthday: Date.new(2022, 3, 14))
    @bag = @household.dry_foods.create!(food_type: "kibble", brand: "orijen", description: "original cat", amount: 1800)
    @tracker = @pet.trackers.create!(date: Date.current, food_type: "wet", brand: "ziwi", description: "lamb", amount: 40)
  end

  def assert_refused
    assert_response :see_other
    assert_equal I18n.t("demo_account.not_allowed"), flash[:alert]
  end

  test "the profile, password and email can't be changed" do
    log_in_as @demo
    patch users_path, params: { user: { username: "Taken", email_address: "mine@else.example", password: "newpassword1", password_confirmation: "newpassword1", current_password: "password123" } }
    assert_refused
    @demo.reload
    assert_equal [ "Demo", User::DEMO_EMAIL ], [ @demo.username, @demo.email_address ]
    assert @demo.authenticate("password123")
  end

  test "the account can't be deleted" do
    log_in_as @demo
    delete users_path, params: { user: { current_password: "password123" } }
    assert_refused
    assert User.exists?(@demo.id)
  end

  test "the cat, the food bag and many records at once can't be deleted" do
    log_in_as @demo
    delete pet_path(@pet)
    assert_refused
    delete dry_food_path(@bag)
    assert_refused
    delete bulk_delete_pet_trackers_path(@pet), params: { tracker_ids: [ @tracker.id ] }
    assert_refused
    assert Pet.exists?(@pet.id)
    assert DryFood.exists?(@bag.id)
    assert Tracker.exists?(@tracker.id)
  end

  test "an app (JSON) request gets a 403" do
    log_in_as @demo
    delete pet_path(@pet, format: :json)
    assert_response :forbidden
    assert_equal I18n.t("demo_account.not_allowed"), response.parsed_body["error"]
  end

  test "other visitors aren't signed out" do
    other_visitor = open_session
    other_visitor.post session_path, params: { email_address: @demo.email_address, password: "password123" }
    log_in_as @demo
    delete other_sessions_path
    assert_refused
    assert_equal 2, @demo.sessions.count
  end

  test "the household can't be handed on" do
    log_in_as @demo
    assert_no_difference "OwnershipTransfer.count" do
      post household_ownership_transfers_path, params: { to_user_id: users(:two).id }
    end
    assert_refused
  end

  test "no confirmation or password reset email goes to its address" do
    log_in_as @demo
    assert_no_enqueued_emails do
      post resend_email_confirmation_path
      delete session_path
      post passwords_path, params: { email_address: User::DEMO_EMAIL }
    end
  end

  test "no Google, LINE or GitHub sign-in can be added to it" do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(provider: "github", uid: "visitor", info: { email: "visitor@else.example", name: "Visitor" })
    log_in_as @demo
    post "/auth/github"
    follow_redirect!
    assert_equal I18n.t("demo_account.not_allowed"), flash[:alert]
    assert_empty @demo.connected_services.reload
  ensure
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth[:github] = nil
  end

  test "trying the app still works: feeding records and the cat's details" do
    log_in_as @demo
    patch pet_path(@pet), params: { pet: { petname: "Mochi2" } }
    assert_equal "Mochi2", @pet.reload.petname
    delete pet_tracker_path(@pet, @tracker)
    assert_not Tracker.exists?(@tracker.id)
  end

  test "other accounts aren't affected" do
    user = users(:one)
    log_in_as user
    delete other_sessions_path
    assert_nil flash[:alert]
  end
end
