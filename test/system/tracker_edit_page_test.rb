require "application_system_test_case"

# The Edit meal page ("Finish first"): come-back times as chips, the leftover with a
# live eaten bar, the meal's details folded under "Edit details", nothing off screen.
class TrackerEditPageTest < ApplicationSystemTestCase
  setup do
    @pet = pets(:one)
    @tracker = @pet.trackers.create!(date: Date.current, feed_time: "08:58", food_type: "wet", brand: "Ciao",
                                     description: "tuna & chicken", amount: 70, come_back_to_eat: "2:14, 4:11, 6:46,",
                                     love: "💕 非常喜歡", hungry: "ate_a_little")
    sign_in_as users(:one)
  end

  teardown { page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride") }

  def screen_width(width)
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: 900, deviceScaleFactor: 2, mobile: width < 760)
  end

  # The browser's time box is typed in its own 12- or 24-hour form, so set it as a picker would.
  def pick_time(time)
    find("#come_back_time").execute_script("this.value = arguments[0]; this.dispatchEvent(new Event('input', { bubbles: true }))", time)
  end

  # The browser's clock, "19:52", as the time box shows it.
  def browser_now
    page.evaluate_script("(d => [d.getHours(), d.getMinutes()].map(n => String(n).padStart(2, '0')).join(':'))(new Date())")
  end

  def come_back_value
    find("#tracker_come_back_to_eat", visible: :all).value
  end

  test "come-back times are chips: remove one, add one in time order, or none at all" do
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)

    assert_selector "[data-chip]", count: 3
    assert_selector "[data-chip]", text: "4:11"
    find("button[aria-label='Remove 4:11']").click
    assert_no_selector "[data-chip]", text: "4:11"

    pick_time "05:30"
    click_on "Add time"
    assert_equal "2:14, 05:30, 6:46", come_back_value
    assert_equal %w[2:14 05:30 6:46], all("[data-chip]").map { |chip| chip["data-chip"] }

    click_on "Didn't come back"
    assert_equal "-", come_back_value
    assert_no_selector "[data-chip]"
    assert_selector "button[aria-pressed=true]", text: "Didn't come back"

    pick_time "10:00"
    click_on "Add time"
    assert_equal "10:00", come_back_value
    assert_selector "button[aria-pressed=false]", text: "Didn't come back"

    # A time picked but not added is kept on saving; a half-typed one doesn't block saving.
    pick_time "12:30"
    click_on "Save changes"
    assert_text "Tracker was successfully updated"
    assert_equal "10:00, 12:30", @tracker.reload.come_back_to_eat
    assert_equal 2, @tracker.frequency
  end

  # Within a minute of the browser's clock, so a minute ticking over mid-test is fine.
  def assert_about_now(time)
    assert_match(/\A\d{2}:\d{2}\z/, time)
    minutes = ->(t) { t.split(":").then { |h, m| h.to_i * 60 + m.to_i } }
    gap = (minutes.(browser_now) - minutes.(time)) % 1440
    assert_includes [ 0, 1 ], gap, "#{time} isn't the time it is now (#{browser_now})"
  end

  test "the time box starts at the time it is now, and Add time adds it" do
    @tracker.update!(come_back_to_eat: "")
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)

    shown = find("#come_back_time").value
    assert_about_now shown
    click_on "Add time"
    assert_equal shown, come_back_value
    # Ready for the next one: back at the time it is now.
    assert_about_now find("#come_back_time").value
  end

  test "saving doesn't add the time filled in for you, only one you picked" do
    @tracker.update!(come_back_to_eat: "")
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)
    assert_not_empty find("#come_back_time").value

    click_on "Save changes"
    assert_text "Tracker was successfully updated"
    assert_equal "", @tracker.reload.come_back_to_eat.to_s

    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)
    pick_time "09:40"
    click_on "Save changes"
    assert_text "Tracker was successfully updated"
    assert_equal "09:40", @tracker.reload.come_back_to_eat
  end

  test "come-back times after midnight go after the evening ones" do
    Time.use_zone(@pet.timezone) { @tracker.update!(feed_time: "20:39", come_back_to_eat: "08:19, 21:13") }
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)

    assert_equal %w[21:13 08:19], all("[data-chip]").map { |chip| chip["data-chip"] }
    pick_time "23:57"
    click_on "Add time"
    assert_equal "21:13, 23:57, 08:19", come_back_value
    assert_equal %w[21:13 23:57 08:19], all("[data-chip]").map { |chip| chip["data-chip"] }
  end

  test "the leftover shows what was eaten, and more than was served can't be saved" do
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)
    assert_text "g of 70 g"

    fill_in "tracker_left_amount", with: "10.2"
    assert_selector "#eaten_line", text: "59.8 g eaten · 85%"
    assert_equal "85%", find("[data-left-amount-target=bar]")["style"][/width: (\d+%)/, 1]

    fill_in "tracker_left_amount", with: "80"
    assert_selector "#left-amount-alert", text: "70"
    assert find_button("Save changes", disabled: true)

    # A bigger serving, changed under Edit details, makes 80 fine.
    assert_no_selector "#tracker_brand"
    find("summary", text: "Edit details").click
    fill_in "tracker_amount", with: "100"
    assert_no_selector "#left-amount-alert"
    assert_selector "#eaten_line", text: "20 g eaten · 20%"
    assert find_button("Save changes", disabled: false)
  end

  test "the answers given show as chosen tiles, whatever language the love answer was saved in" do
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)

    assert find("#tracker_hungry_ate_a_little", visible: :all).checked?
    assert find("input[name='tracker[love]'][value='💕 Love it So Much']", visible: :all).checked?
    assert_selector "h1", text: "Finish meal"
  end

  test "in dark mode the time and date boxes draw their clock and calendar icons light" do
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)
    schemes = -> { page.evaluate_script("[...document.querySelectorAll('#come_back_time, #tracker_date, #tracker_feed_time')].map(i => getComputedStyle(i).colorScheme)") }

    # The page starts in the computer's own light or dark mode, so set each one.
    page.execute_script("document.documentElement.classList.remove('dark')")
    assert_equal %w[normal normal normal], schemes.()
    page.execute_script("document.documentElement.classList.add('dark')")
    assert_equal %w[dark dark dark], schemes.()
  end

  test "nothing is wider than the screen, phone to laptop, light and dark" do
    visit edit_pet_tracker_url(@pet, @tracker, locale: :en)
    [ 320, 360, 390, 760, 1280 ].each do |width|
      screen_width(width)
      [ false, true ].each do |dark|
        page.execute_script("document.documentElement.classList.toggle('dark', #{dark})")
        overflow = page.evaluate_script("document.documentElement.scrollWidth - document.documentElement.clientWidth")
        assert_operator overflow, :<=, 0, "#{width}px #{dark ? 'dark' : 'light'} scrolls sideways by #{overflow}px"
      end
    end
  end
end
