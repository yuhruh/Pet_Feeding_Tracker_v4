require "test_helper"
require "capybara/selenium/driver"

# Capybara 3.40 ends its reset between tests by asking Chrome to clear data for
# the origin "*", which Chrome 158 refuses as "* is not a valid URL". Everything
# else in the reset has run by then, so clear the cookies and this test
# server's local storage instead. Remove once Capybara stops sending "*".
module ChromeResetWithoutWildcardOrigin
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => error
    raise unless error.message.include?("is not a valid URL")

    execute_cdp("Network.clearBrowserCookies")
    origin = Capybara.current_session.server&.base_url
    execute_cdp("Storage.clearDataForOrigin", origin: origin, storageTypes: "local_storage") if origin
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  def sign_in_as(user)
    visit new_session_url
    assert_selector "h1", text: /Sign In Cat Trackers App/i

    find("#email_address").set(user.email_address)
    find("#password").set("password123")

    click_on "Sign in"

    if user.sign_in_count.to_i > 1
      assert_selector "h1", text: /#{user.username}'s cat list/i
      assert_text "Welcome back to Cat Feeding Tracker, #{user.username.capitalize}"
    else
      assert_selector "h1", text: "Add A Cat"
      assert_text "Hello, #{user.username.capitalize} 👋. This is your first time to sign in, please add a new cat first for further tracker."
    end
  end
end
