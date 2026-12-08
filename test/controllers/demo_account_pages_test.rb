require "test_helper"

# The demo account shows what it can't do before a visitor tries it: a Demo bar
# on every page and greyed, locked buttons where DemoAccountGuard refuses.
class DemoAccountPagesTest < ActionDispatch::IntegrationTest
  setup do
    @demo = User.create!(username: "Demo", email_address: User::DEMO_EMAIL, password: "password123", timezone: "Asia/Taipei")
    @pet = Household.for_owner(@demo).pets.create!(petname: "Mochi", gender: "♀️ Female", birthday: Date.new(2022, 3, 14))
    @pet.household.dry_foods.create!(food_type: "kibble", brand: "orijen", description: "original cat", amount: 1800)
    @pet.trackers.create!(date: Date.current, food_type: "wet", brand: "ziwi", description: "lamb", amount: 40)
  end

  def locked = I18n.t("demo_account.locked_note")

  test "every page has the Demo bar with Sign up" do
    log_in_as @demo
    [ pets_path, pet_path(@pet), users_path, household_path, today_path ].each do |path|
      get path
      assert_select "#demo-bar", 1, "on #{path}"
      assert_select "#demo-bar a[href=?]", new_registrations_path
    end
  end

  test "the profile locks delete, sign-in methods and the confirmation email" do
    log_in_as @demo
    get users_path
    assert_select "button[disabled]", text: I18n.t("users.show.delete_profile_button")
    assert_select "button[disabled]", text: I18n.t("users.show.resend_confirmation")
    assert_select "button[disabled]", text: I18n.t("users.sign_in_methods.connect"), count: ConnectedService::PROVIDERS.size
    assert_select "a[data-turbo-method=delete][href=?]", users_path, count: 0
    assert_select "form[action=?]", resend_email_confirmation_path, count: 0
  end

  test "the profile form is shown but can't be sent" do
    log_in_as @demo
    get edit_users_path
    assert_select "fieldset[disabled] input[name='user[email_address]']"
    assert_select "button[disabled]", text: I18n.t("users.edit.update_profile_button")
    assert_select "input[type=submit]", count: 0
  end

  test "the cat, the food bag, bulk delete, invitations and transfers are locked" do
    log_in_as @demo
    get pet_path(@pet)
    assert_select "button[disabled]", text: I18n.t("pets.show.destroy_profile", petname: "Mochi")
    get dry_foods_path
    assert_select "button[disabled][title=?]", locked
    assert_select "a[data-turbo-method=delete]", count: 0, message: "no delete link, the menu's included"
    get pet_trackers_path(@pet)
    assert_select "button[disabled]", text: I18n.t("trackers.index.delete_selected")
    get household_path
    assert_select "button[disabled]", text: I18n.t("households.show.send_invitation")
    assert_select "input[name=email][disabled]"
    assert_select "button[disabled]", text: I18n.t("households.show.create_link")
  end

  test "Sign up in the bar opens the sign-up form" do
    log_in_as @demo
    get new_registrations_path
    assert_response :success
  end

  test "other accounts see no Demo bar and no locks" do
    log_in_as users(:one)
    get users_path
    assert_select "#demo-bar", 0
    assert_no_match locked, response.body
    assert_select "a[data-turbo-method=delete][href=?]", users_path
  end
end
