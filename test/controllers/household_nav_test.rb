require "test_helper"

# The top bar: Today for everyone; owners find the household page and care
# records in the account menu (and on a phone, under More).
class HouseholdNavTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  test "an owner finds Today in the bar and the household in the account menu" do
    log_in_as(users(:one))
    get users_url(**L)

    assert_select "nav a[href='#{today_path(**L)}']", text: "Today"
    assert_select "#nav-account a[href='#{household_path(**L)}']", text: /Household settings/
    assert_select "#nav-account a[href='#{household_care_records_path(**L)}']", text: /Care records/
    assert_select "#sheet-more a[href='#{household_care_records_path(**L)}']", text: /Care records/
  end

  test "a caregiver without a household gets Today, Trackers and the account menu, without the owner's pages" do
    mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                       password: "password123", timezone: "Asia/Taipei")
    households(:one).memberships.create!(user: mom, role: :caregiver)
    log_in_as(mom)
    get today_url(**L)

    assert_select "nav a[href='#{today_path(**L)}'][aria-current=page]", text: "Today"
    assert_select "nav a[href='#{pet_trackers_path(pets(:one), **L)}']", text: "Trackers"
    assert_select "#tab-bar a[href='#{dry_foods_path(**L)}']", count: 0
    assert_select "nav a[href='#{dry_foods_path(**L)}']", count: 0
    assert_select "a[href='#{household_care_records_path(**L)}']", count: 0
    assert_select "#nav-account a[href='#{pets_path(**L)}']", count: 0
  end

  test "the household page links to the care records and their CSV" do
    log_in_as(users(:one))
    get household_url(**L)

    assert_select "#care_records a[href='#{household_care_records_path(**L)}']", text: /View and change care records/
    assert_select "#care_records a[href='#{household_care_records_path(format: :csv, **L)}'][data-turbo=false]"
  end
end
