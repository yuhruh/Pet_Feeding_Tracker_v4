require "test_helper"

# The to-do strip on a cat's Trackers page: the household's overdue and due jobs (and,
# for the owner, dry food about to run out) as chips that open their lists; Done records
# the job and comes back here; "Hide today" folds the strip into a To do button until
# the person's tomorrow.
class TodoStripTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @household = @pet.household
    @today = Time.current.in_time_zone(@household.time_zone).to_date
    @fountain = @household.care_spots.create!(kind: :water_fountain, name: "Kitchen")
    @mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                        password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: @mom, role: :caregiver)
    @household.dry_foods.update_all(days_remaining: nil) # the fixture bag's date has passed
  end

  def user_today(user) = Time.current.in_time_zone(TodoList.zone_of(user)).to_date

  def due_jobs!
    @cleaned = @fountain.care_routines.create!(action: "cleaned", every_hours: 96, started_on: @today - 5)  # 1 day overdue
    @refilled = @fountain.care_routines.create!(action: "refilled", every_hours: 24, started_on: @today - 1) # due today
    @filter = @fountain.care_routines.create!(action: "filter_changed", every_hours: 48, started_on: @today - 1) # due tomorrow
  end

  test "the strip counts overdue, today and coming up, and each chip opens its jobs" do
    due_jobs!
    low = @household.dry_foods.create!(brand: "曙光", description: "無穀滋養鴨肉", food_type: "Kibble", amount: 300, left_amount: 30, total_ate_amount: 270)
    low.update_columns(left_amount: 30, days_remaining: user_today(@owner)) # set_left_amount would recount it

    log_in_as(@owner)
    get pet_trackers_url(@pet, **L)
    assert_select "#trackers_page[data-controller=todo]"
    assert_select "#todo_strip #todo_chip_overdue", text: /1 overdue/
    assert_select "#todo_strip #todo_chip_today", text: /2 today/, message: "the refill and the bag that runs out today"
    assert_select "#todo_strip #todo_chip_soon", text: /1 coming up/
    assert_select "#todo_overdue[hidden]", text: /Kitchen · Fountain cleaned\s+1 day overdue/
    assert_select "#todo_today", text: /曙光 · 無穀滋養鴨肉\s+30 g left · runs out today/
    assert_select "#todo_today a[href=?]", restock_dry_food_path(low, **L), text: /Restock/
    assert_select "#todo_overdue form[action=?] input[name=return_to][value=?]", care_events_path(**L), pet_trackers_path(@pet, **L)
    assert_select "#todo_button", count: 0, message: "the button only replaces the strip after Hide today"
    assert_select "#todo_strip form[action=?]", hide_todo_path(**L), text: /Hide today/
  end

  test "Done records the job and comes back to the Trackers page" do
    due_jobs!
    log_in_as(@mom)
    assert_difference -> { @fountain.care_events.count } do
      post care_events_url(**L), params: { care_spot_id: @fountain.id, care_action: "cleaned", return_to: pet_trackers_path(@pet, **L) }
    end
    assert_redirected_to pet_trackers_path(@pet, **L)
    assert_match(/Done: /, flash[:notice])

    get pet_trackers_url(@pet, **L)
    assert_select "#todo_chip_overdue", count: 0
    assert_select "#todo_chip_today", text: /1 today/
    assert_select "#todo_today", text: /Refilled/
    assert_select "#todo_today a", text: /Restock/, count: 0, message: "dry food is the owner's"
  end

  test "return_to can't send people to another site" do
    due_jobs!
    log_in_as(@mom)
    post care_events_url(**L), params: { care_spot_id: @fountain.id, care_action: "cleaned", return_to: "https://evil.example.com/x" }
    assert_redirected_to today_path(**L)
  end

  test "Hide today folds the strip into a To do button until the person's tomorrow" do
    due_jobs!
    log_in_as(@owner)
    patch hide_todo_url(**L), headers: { "HTTP_REFERER" => pet_trackers_url(@pet, **L) }
    assert_redirected_to pet_trackers_url(@pet, **L)
    assert_equal user_today(@owner), @owner.reload.todo_hidden_on

    get pet_trackers_url(@pet, **L)
    assert_select "#todo_strip", count: 0
    assert_select "#todo_button", text: /2/, message: "overdue + due today"
    assert_select "#todo_all[hidden]", text: /Fountain cleaned.*Refilled.*1 coming up/m

    # Hidden for this person only.
    log_in_as(@mom)
    get pet_trackers_url(@pet, **L)
    assert_select "#todo_strip"

    # The next day it's back while jobs are still open.
    log_in_as(@owner)
    travel 1.day do
      get pet_trackers_url(@pet, **L)
      assert_select "#todo_strip"
      assert_select "#todo_button", count: 0
    end
  end

  test "no strip when nothing is overdue or due today, and none for viewers" do
    @fountain.care_routines.create!(action: "filter_changed", every_hours: 48, started_on: @today - 1) # tomorrow only
    log_in_as(@owner)
    get pet_trackers_url(@pet, **L)
    assert_select "#todo_strip", count: 0
    assert_select "#trackers_page[data-controller]", count: 0

    @fountain.care_routines.delete_all
    due_jobs!
    grandma = User.create!(username: "grandma", email_address: "grandma@example.com", email_address_confirmation: "grandma@example.com",
                           password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: grandma, role: :viewer)
    log_in_as(grandma)
    get pet_trackers_url(@pet, **L)
    assert_select "#todo_strip", count: 0
  end
end
