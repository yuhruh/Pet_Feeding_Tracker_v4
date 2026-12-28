require "test_helper"

class StatsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @before = ENV["ADMIN_EMAILS"]
    ENV["ADMIN_EMAILS"] = "someone@example.com, One@Example.com"
  end
  teardown { ENV["ADMIN_EMAILS"] = @before }

  test "the admin sees every tab and period in every language" do
    log_in_as(@admin)
    PageVisit.create!(visited_on: AppStats.today, visitor_hash: "a", page: "home", source: "linkedin", country_code: "JP")
    PageVisit.create!(visited_on: AppStats.today, visitor_hash: "b", page: "sign_up")
    I18n.available_locales.each do |locale|
      StatsController::TABS.product(AppStats::PERIODS).each do |tab, period|
        get stats_path(tab: tab, period: period, locale: locale)
        assert_response :success
        assert_no_match(/translation missing/i, response.body)
        assert_select "a[aria-current=page]", text: I18n.t("stats.show.tabs.#{tab}", locale: locale)
      end
    end
  end

  test "an unknown tab or period shows the first ones, and an empty visitors tab says so" do
    log_in_as(@admin)
    get stats_path(tab: "junk", period: "junk")
    assert_select "#stats_active_households"
    get stats_path(tab: "visitors")
    assert_select "p", text: I18n.t("stats.show.no_visitors_yet")
  end

  test "it names nobody" do
    log_in_as(@admin)
    StatsController::TABS.each do |tab|
      get stats_path(tab: tab)
      assert_select "#stats", text: /two@example|usertwo|MyString/, count: 0
    end
  end

  test "anyone else gets the 404 page and no link" do
    get stats_path
    assert_response :not_found

    log_in_as(users(:two))
    get stats_path
    assert_response :not_found
    assert_no_match "Active households", response.body
    get users_path
    assert_select "a[href='#{stats_path}']", count: 0
  end

  test "the admin's link is in the account menu and the phone's More sheet" do
    log_in_as(@admin)
    get users_path
    assert_select "#nav-account a[href='#{stats_path}']"
    assert_select "#sheet-more a[href='#{stats_path}']"
    assert_select "a[href='#{stats_path}'] img[src*=analytics_icon]", 2
    get stats_path
    assert_select "#stats img[src*=analytics_icon]", 1
  end

  test "an unconfirmed address, the demo account, or an empty setting is no admin" do
    assert @admin.admin?
    @admin.email_confirmed_at = nil
    assert_not @admin.admin?

    ENV["ADMIN_EMAILS"] = User::DEMO_EMAIL
    assert_not User.new(email_address: User::DEMO_EMAIL, email_confirmed_at: Time.current).admin?
    ENV.delete("ADMIN_EMAILS")
    assert_not users(:two).admin?
  end
end
