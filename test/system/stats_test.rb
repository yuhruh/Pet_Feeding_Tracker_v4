require "application_system_test_case"

class StatsTest < ApplicationSystemTestCase
  setup do
    @before = ENV["ADMIN_EMAILS"]
    ENV["ADMIN_EMAILS"] = users(:one).email_address
  end
  teardown { ENV["ADMIN_EMAILS"] = @before }

  test "the admin opens Stats, changes the period and looks at each tab" do
    sign_in_as(users(:one))
    visit stats_url(locale: :en)
    assert_selector "[data-controller=echart] canvas", count: 2
    within("#stats") { click_link "4W" }
    assert_selector "a[aria-current=true]", text: "4W"
    within("#stats") { click_link "Features" }
    assert_text(/what households used/i)
    assert_selector "a[aria-current=true]", text: "4W"
    within("#stats") { click_link "Countries" }
    assert_text "Taiwan"
  end

  test "a public page opened in a browser is counted" do
    agent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/161.0.0.0 Safari/537.36"
    browser = page.driver.browser
    browser.execute_cdp("Network.setUserAgentOverride", userAgent: agent)
    visit about_url(locale: :en, utm_source: "linkedin")
    20.times { PageVisit.exists? ? break : sleep(0.1) }
    assert_equal [ "about", "linkedin" ], PageVisit.sole.values_at(:page, :source)
  ensure
    browser&.execute_cdp("Network.setUserAgentOverride", userAgent: "")
  end
end
