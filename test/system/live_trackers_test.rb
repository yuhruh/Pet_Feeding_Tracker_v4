require "application_system_test_case"

# The Trackers page on a computer stays current while a meal is logged on a phone:
# it refreshes in place, keeps what the person opened, waits while meals are ticked
# for Delete, and catches up after the computer was away or lost its connection.
class LiveTrackersTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale
  NOTICE = "New meal or care from another device"

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    # The refresh broadcasts are jobs; run them as they come, like the worker does.
    @queue_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :inline
  end

  teardown { ActiveJob::Base.queue_adapter = @queue_adapter }

  def open_trackers
    sign_in_as @owner
    visit pet_trackers_url(@pet, locale: LOCALE)
    assert_selector "turbo-cable-stream-source[connected]", visible: false, wait: 10
    page.execute_script("window.__notReloaded = true")
  end

  def assert_not_reloaded = assert(page.evaluate_script("window.__notReloaded === true"), "the page was reloaded")

  # A meal logged on another device (the phone).
  def log_meal(brand) = @pet.trackers.create!(date: Date.current, feed_time: "08:00", food_type: "Wet", brand: brand, description: "tuna", amount: 40)

  def meal_row(meal) = "##{ActionView::RecordIdentifier.dom_id(meal)}"

  test "a meal logged on the phone appears without reloading, and opened sections stay open" do
    open_trackers
    find("#more_filters summary").click
    assert_selector "#more_filters[open]"

    meal = log_meal("Phone brand")
    assert_selector meal_row(meal), text: /Phone brand/i, wait: 10
    assert_selector "#more_filters[open]"
    assert_not_reloaded
  end

  test "the update waits while meals are ticked for Delete, then comes in" do
    old = log_meal("Older meal")
    open_trackers
    find("#tracker_ids_#{old.id}").check

    meal = log_meal("While ticked")
    sleep 1.5
    assert_no_selector meal_row(meal)
    assert find("#tracker_ids_#{old.id}").checked?, "the tick is kept"
    assert_text NOTICE

    find("#tracker_ids_#{old.id}").uncheck
    assert_selector meal_row(meal), text: /While ticked/i, wait: 10
    assert_no_text NOTICE
    assert_not_reloaded
  end

  test "a cursor left in the search box doesn't stop updates, but a half-filled form does" do
    open_trackers
    find("#tracker_search input[type=search]").click
    2.times do |n| # the second one: the cursor is still there after an update
      meal = log_meal("Cursor only #{n}")
      assert_selector meal_row(meal), wait: 10
    end

    page.execute_script("document.querySelector('#share_settings').open = true")
    duration = find("#share_settings select")
    was = duration.find("option[selected]").text
    duration.click
    duration.select(duration.all("option").map(&:text).without(was).first)
    chosen = duration.value
    find("h1", match: :first).click
    waiting = log_meal("While filling in")
    assert_text NOTICE, wait: 10
    assert_no_selector meal_row(waiting)
    assert_equal chosen, duration.value

    duration.select(was)
    find("h1", match: :first).click
    assert_selector meal_row(waiting), wait: 10
    assert_no_text NOTICE
    assert_not_reloaded
  end

  test "an update keeps the message strip and doesn't bring back the closed banner" do
    open_trackers
    find("#gemini-key-banner button").click
    assert_no_selector "#gemini-key-banner"
    page.execute_script(<<~JS)
      document.querySelector("#trackers_page").insertAdjacentHTML("beforebegin", '<div class="alert-message">Deleted. Undo</div>')
    JS
    meal = log_meal("Phone brand")
    assert_selector meal_row(meal), wait: 10
    assert_selector ".alert-message", text: "Undo"
    assert_no_selector "#gemini-key-banner"
    assert_not_reloaded
  end

  test "the person's own save while busy isn't called news from another device" do
    old = log_meal("Older meal")
    open_trackers
    find("#tracker_ids_#{old.id}").check
    page.execute_script(<<~JS)
      Turbo.session.recentRequests.add("mine")
      Turbo.renderStreamMessage('<turbo-stream action="refresh" request-id="mine"></turbo-stream>')
    JS
    sleep 0.5
    assert_no_text NOTICE
  end

  test "catches up when the connection comes back and when shown again after a minute away" do
    open_trackers
    ActiveJob::Base.queue_adapter = :test # the computer misses these broadcasts

    missed = log_meal("Missed while offline")
    sleep 1
    assert_no_selector meal_row(missed)
    page.execute_script(<<~JS)
      const source = document.querySelector("turbo-cable-stream-source")
      source.removeAttribute("connected")
      setTimeout(() => source.setAttribute("connected", ""), 50)
    JS
    assert_selector meal_row(missed), text: /Missed while offline/i, wait: 10

    asleep = log_meal("Missed while asleep")
    page.execute_script(<<~JS)
      let state = "hidden"
      Object.defineProperty(document, "visibilityState", { configurable: true, get: () => state })
      document.dispatchEvent(new Event("visibilitychange"))
      const now = Date.now
      Date.now = () => now() + 61 * 1000
      state = "visible"
      document.dispatchEvent(new Event("visibilitychange"))
    JS
    assert_selector meal_row(asleep), text: /Missed while asleep/i, wait: 10
    assert_not_reloaded
  end
end
