require "application_system_test_case"

# The menus in the navigation bar keep working after the Today page refreshes
# itself (a tap redirects back to Today, which Turbo morphs in place).
class NavigationMenusTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    @box = households(:one).care_spots.create!(kind: :litter_box, name: "Upstairs box", position: 0)
  end

  def sign_in(user)
    visit new_session_url(locale: LOCALE)
    find("#email_address").set(user.email_address)
    find("#password").set("password123")
    click_on "Sign in"
    assert_no_selector "#email_address", wait: 10
  end

  def account_menu_toggles
    find(".btn[data-target='nav-account']").click
    assert_selector "#nav-account", visible: true
    find(".btn[data-target='nav-account']").click
    assert_selector "#nav-account", visible: :hidden
  end

  # Waits for a change the page doesn't show.
  def eventually(seconds: 5)
    deadline = Time.now + seconds
    until (result = yield) || Time.now > deadline
      sleep 0.1
    end
    result
  end

  # Each tap redirects back to Today, which morphs and fires turbo:load again.
  def tap(button, on:)
    count = CareEvent.count
    find("#" + ActionView::RecordIdentifier.dom_id(*Array(on))).click_on button
    # The notice from an earlier tap may still be showing, so wait for the record itself.
    assert eventually { CareEvent.count == count + 1 }, "#{button} recorded"
    assert_selector "#care_notice"
  end

  test "the account menu opens and leads to the care records" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='nav-account']").click
    assert_selector "#nav-account", visible: true
    within("#nav-account") { click_on "Care records" }
    assert_selector "h1", text: "Care records"
  end

  test "with two cats, the Health menu asks which cat" do
    momo = households(:one).pets.create!(petname: "Momo")
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='nav-health']").click
    within("#nav-health") { find("a[href='#{pet_health_checks_path(momo, locale: LOCALE)}']").click }
    assert_selector "h1", text: "Momo's health checks"
    assert_selector ".btn[data-target='nav-health'][aria-current=page]"
  end

  test "signing out from the account menu" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='nav-account']").click
    within("#nav-account") { click_on "Sign out" }
    assert_selector "#email_address"
  end

  test "the Trackers menu opens and closes after taps on Today" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    account_menu_toggles

    tap "🍽 Fed", on: [ @pet, :care ]
    account_menu_toggles
    tap "🚽 Scooped", on: @box
    account_menu_toggles
  end

  test "the dark mode switch flips once per click after a tap on Today" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    tap "🍽 Fed", on: [ @pet, :care ]

    dark = page.evaluate_script("document.documentElement.classList.contains('dark')")
    find("#theme-toggle").click
    assert_equal !dark, page.evaluate_script("document.documentElement.classList.contains('dark')")
  end

  test "a click outside closes an open menu" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='nav-account']").click
    assert_selector "#nav-account", visible: true
    page.driver.browser.action.move_to_location(10, 1000).click.perform # well below the menus
    assert_selector "#nav-account", visible: :hidden
  end

  test "on a phone, More opens its sheet after a tap on Today, and the backdrop closes it" do
    sign_in(@owner)
    page.driver.browser.manage.window.resize_to(400, 900)
    visit today_url(locale: LOCALE)
    tap "🍽 Fed", on: [ @pet, :care ]

    find(".btn[data-target='sheet-more']").click
    assert_selector "#sheet-more", visible: true
    within("#sheet-more") do
      assert_link "Care records", href: household_care_records_path(locale: LOCALE)
      assert_no_link I18n.t("layouts.navigation.get_started")
    end
    # The Gemini key banner stays at the top of the screen.
    assert_selector "#gemini-key-banner"
    page.driver.browser.action.move_to_location(10, 60).click.perform # the dimmed page above the sheet
    assert_selector "#sheet-more", visible: :hidden
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  test "on a phone with two cats, the Health tab asks which cat" do
    momo = households(:one).pets.create!(petname: "Momo")
    sign_in(@owner)
    page.driver.browser.manage.window.resize_to(400, 900)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='sheet-health']").click
    within("#sheet-health") { find("a[href='#{pet_health_checks_path(momo, locale: LOCALE)}']").click }
    assert_selector "h1", text: "Momo's health checks"
    assert_selector "#tab-bar .btn[data-target='sheet-health'][aria-current=page]"
    assert_selector "#sheet-health", visible: :hidden
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  test "on a phone, a Save bar that sticks to the bottom sits above the tab bar" do
    sign_in(@owner)
    resize_viewport(400)
    visit new_dry_food_url(locale: LOCALE)
    tab_bar = page.evaluate_script("document.getElementById('tab-bar').getBoundingClientRect().height")
    assert_equal "#{tab_bar.round}px", page.evaluate_script("getComputedStyle(document.querySelector('.above-tab-bar')).bottom")
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  # The full bar from 1150px (the nav breakpoint in config/tailwind.config.js), the tab bar below it.
  test "the navigation bar shows every item from 1150px wide and the tab bar below that" do
    sign_in(@owner)
    { 1149 => false, 1150 => true }.each do |width, full_bar|
      page.driver.browser.manage.window.resize_to(width, 900)
      inner = page.evaluate_script("window.innerWidth")
      page.driver.browser.manage.window.resize_to(width + (width - inner), 900) if inner != width
      visit today_url(locale: LOCALE)
      assert_equal width, page.evaluate_script("window.innerWidth")
      assert_selector ".btn[data-target='nav-account']", visible: full_bar ? true : :hidden
      assert_selector "#tab-bar", visible: full_bar ? :hidden : true
    end
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  def resize_viewport(width)
    page.driver.browser.manage.window.resize_to(width, 900)
    inner = page.evaluate_script("window.innerWidth")
    page.driver.browser.manage.window.resize_to(width + (width - inner), 900) if inner != width
  end

  # Below 1440px the footer's links sit on one centered row above the icons; from 1440px, beside them.
  test "the footer's links stay on one row from 960px, beside the icons from 1440px" do
    sign_in(@owner)
    { 960 => false, 1149 => false, 1300 => false, 1440 => true }.each do |width, side_by_side|
      resize_viewport(width)
      visit today_url(locale: LOCALE)
      links, icons = page.evaluate_script(<<~JS)
        [...document.querySelectorAll('footer > div > div')].map(group => {
          const r = group.getBoundingClientRect();
          return { top: r.top, bottom: r.bottom, rows: new Set([...group.children].map(c => { const k = c.getBoundingClientRect(); return Math.round((k.top + k.height / 2) / 30) })).size };
        })
      JS
      assert_equal 1, links["rows"], "footer links wrapped at #{width}px"
      assert_equal side_by_side, icons["top"] < links["bottom"], "footer layout at #{width}px"
    end
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  # The nav breakpoint (1150px) is only for the menu: pages stay 960px wide until 1440px.
  test "page content keeps its width between the nav and xl breakpoints" do
    sign_in(@owner)
    resize_viewport(1300)
    visit today_url(locale: LOCALE)
    assert_equal "960px", page.evaluate_script("getComputedStyle(document.querySelector('footer .container')).maxWidth")
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  test "the home page tabs switch panels" do
    visit home_url(locale: LOCALE)
    assert_selector ".panel-2", visible: :hidden
    find(".tab[data-target='panel-2']").click
    assert_selector ".panel-2", visible: true
    assert_selector ".panel-1", visible: :hidden
  end

  test "clicking an organ on the health checks page shows its report" do
    sign_in(@owner)
    visit pet_health_checks_url(@pet, locale: LOCALE)
    assert_selector "#liver", visible: :hidden
    find(".organ[data-target='liver']", match: :first).click
    assert_selector "#liver", visible: true
    assert_selector "#kidney", visible: :hidden
  end

  test "an open menu stays open when someone else's tap refreshes Today" do
    sign_in(@owner)
    visit today_url(locale: LOCALE)
    find(".btn[data-target='nav-account']").click
    assert_selector "#nav-account", visible: true

    page.execute_script("document.documentElement.dataset.refreshed = '0'; document.addEventListener('turbo:morph', () => document.documentElement.dataset.refreshed = '1', { once: true }); Turbo.session.refresh(location.href)")
    assert_selector "html[data-refreshed='1']"
    assert_selector "#nav-account", visible: true
  end
end
