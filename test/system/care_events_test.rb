require "application_system_test_case"

# The Today page in a browser: a caregiver taps, adds details, builds one water
# record with the checkboxes, changes a time and undoes a tap; the owner adds a
# feeding to trackers; the viewer link shows the records with no buttons.
class CareEventsTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @household = households(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    @box = @household.care_spots.create!(kind: :litter_box, name: "Upstairs box", position: 0)
    @fountain = @household.care_spots.create!(kind: :water_fountain, name: "Kitchen fountain", position: 1)
    @bag = @household.dry_foods.create!(food_type: "Kibble", brand: "Aurora", description: "Duck", amount: 1500)
    @mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                        password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: @mom, role: :caregiver)
  end

  def sign_in(user, lands_on:)
    visit new_session_url(locale: LOCALE)
    find("#email_address").set(user.email_address)
    find("#password").set("password123")
    click_on "Sign in"
    assert_selector "h1", text: lands_on, wait: 10 # the first page after sign-in can be slow when the whole suite runs
  end

  # Waits for a change the page doesn't show.
  def eventually(seconds: 5)
    deadline = Time.now + seconds
    until (result = yield) || Time.now > deadline
      sleep 0.1
    end
    result
  end

  def row(record) = find("##{ActionView::RecordIdentifier.dom_id(*Array(record))}")

  test "a caregiver records care, the owner adds it to trackers, a viewer sees it" do
    sign_in(@mom, lands_on: "Today")

    # Fed, then feeding details with a suggestion from the household's bags
    row([ @pet, :care ]).click_on "Fed"
    within("#care_notice") { assert_text "Aji: fed" }
    within("#care_notice") { click_on "Change" }
    within("#care_notice") { click_on "Add details" }
    select "Kibble", from: "Food type"
    select "Aurora Duck (1500 g left)", from: "Suggestions"
    assert_field "Brand", with: "Aurora"
    fill_in "Amount (g)", with: "40"
    click_on "Save"
    assert_text "Aurora Duck · 40 g"
    fed = CareEvent.fed.sole
    assert_equal({ "food_type" => "kibble", "brand" => "Aurora", "description" => "Duck", "amount_g" => "40", "dry_food_id" => @bag.id.to_s }, fed.details)

    # Refilled, then the notice's checkboxes add the cleaning to the same record
    row(@fountain).click_on "Refilled"
    assert_selector "#care_notice", text: "Kitchen fountain: refilled"
    within("#care_notice") { click_on "Change" }
    within("#care_notice") { check "Fountain cleaned" }
    assert_text "Kitchen fountain: refilled, fountain cleaned"
    assert_equal %w[refilled cleaned], CareEvent.water.sole.actions

    # Scooped, then "10 min ago"
    row(@box).click_on "Scooped"
    assert_selector "#care_notice", text: "Upstairs box: scooped"
    within("#care_notice") { click_on "Change" }
    within("#care_notice") { click_on "10 min ago" }
    scooped = CareEvent.litter.sole
    assert eventually { scooped.reload.occurred_at < 9.minutes.ago }, "the time moved back 10 minutes"

    # An accidental tap, undone
    row(@box).click_on "♻️ Full change"
    assert_selector "#care_notice", text: "Upstairs box: full change"
    within("#care_notice") { click_on "Undo" }
    assert_text "Undone."
    assert_no_selector "#care_notice"
    assert CareEvent.litter.order(:id).last.undone?

    # The owner adds Mom's feeding to trackers
    find(".btn[data-target='nav-account']").click
    within("#nav-account") { click_on "Sign out" }
    sign_in(@owner, lands_on: /my cats/i)
    visit today_url(locale: LOCALE)
    find("##{ActionView::RecordIdentifier.dom_id(fed)} a").click # the record opens its page
    click_on "Add to trackers"
    assert_field "tracker[brand]", with: "Aurora"
    choose "tracker_hungry_eat_right_away", allow_label_click: true # the owner adds what only they record
    click_on "Add a record for Aji", match: :first
    assert eventually { fed.reload.tracker_id }, "the feeding is linked to the new tracker"
    assert_equal fed.tracker, @pet.trackers.order(:id).last

    # The viewer link shows it all, with no buttons
    link = @household.viewer_links.create!(name: "Grandma", created_by: @owner)
    visit viewer_page_url(token: link.token, locale: LOCALE)
    within("#today_status") do
      assert_text "Kitchen fountain: refilled, fountain cleaned · Mom"
      assert_text "Aji: fed · Mom"
      assert_no_selector "button"
    end
  end

  test "the saved notice sits in the tapped card, closes with ✕, and another job joins the record" do
    sign_in(@mom, lands_on: "Today")
    row(@fountain).click_on "Refilled"
    within(row(@fountain)) do
      assert_selector "#care_notice", text: "Saved"
      assert_text "Did another job too? Tap it to add it."
      assert_includes [ "rgb(236, 253, 245)", "rgba(16, 185, 129, 0.1)" ], page.evaluate_script("getComputedStyle(document.querySelector('#care_notice').closest('li')).backgroundColor")
      assert_equal "rgb(4, 120, 87)", job_color("refilled")
      assert_not_equal "rgb(4, 120, 87)", job_color("cleaned")

      find("#care_notice button[aria-label='Close']").click
      assert_no_selector "#care_notice"
      assert_no_text "Did another job too?"
      assert_not_equal "rgb(4, 120, 87)", job_color("refilled")

      click_on "Fountain cleaned"
      assert_selector "#care_notice", text: "Kitchen fountain: refilled, fountain cleaned"
      assert_equal "rgb(4, 120, 87)", job_color("cleaned")
      click_on "Filter changed"
      assert_selector "#care_notice", text: "filter changed"
      assert_no_text "Did another job too?"
    end
    assert_equal %w[refilled cleaned filter_changed], CareEvent.water.sole.actions

    # The next tap's notice takes over from this one, in its own card.
    row([ @pet, :care ]).click_on "Fed"
    assert_selector "#care_notice", text: "Aji: fed"
    assert_selector "#care_notice", count: 1
    assert_no_selector "##{ActionView::RecordIdentifier.dom_id(@fountain)} #care_notice"
  end

  test "the saved notice goes away after 10 seconds, but not while Change is open" do
    sign_in(@mom, lands_on: "Today")
    row(@fountain).click_on "Refilled"
    assert_selector "#care_notice"
    find("h1").hover # the mouse on the notice would pause it
    assert_no_selector "#care_notice", wait: 14

    row([ @pet, :care ]).click_on "Fed"
    within("#care_notice") { click_on "Change" }
    find("h1").hover
    sleep 11
    within("#care_notice") { assert_link "Add details" }
  end

  test "Done at the top brings the card with the notice into view" do
    8.times { |i| @household.care_spots.create!(kind: :water_bowl, name: "Bowl #{i}", position: 2 + i) }
    last = @household.care_spots.order(:position).last
    last.care_routines.create!(action: "refilled", every_hours: 24, started_on: Date.yesterday)
    sign_in(@mom, lands_on: "Today")
    find("##{ActionView::RecordIdentifier.dom_id(@household, :needs_doing)} button").click
    assert_selector "##{ActionView::RecordIdentifier.dom_id(last)} #care_notice"
    in_view = "(() => { const r = document.querySelector('#care_notice').getBoundingClientRect(); return r.top >= 60 && r.bottom <= innerHeight })()"
    assert eventually { page.evaluate_script(in_view) }, "the notice is on screen"
  end

  def job_color(job)
    page.evaluate_script("getComputedStyle(document.querySelector('##{ActionView::RecordIdentifier.dom_id(@fountain)} [data-job=#{job}]')).backgroundColor")
  end
end
