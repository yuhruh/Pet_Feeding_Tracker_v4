require "application_system_test_case"

class TrackersTest < ApplicationSystemTestCase
  include ActionView::RecordIdentifier

  setup do
    @user = users(:one)
    @pet = pets(:one)
    @tracker = trackers(:one)
    @dry_food = dry_foods(:one)
  end

  test "visiting the index" do
    sign_in_as @user
    visit pet_trackers_url(locale: I18n.default_locale, pet_id: @pet.id)

    assert_selector "h1", text: "#{@pet.petname.capitalize}'s Trackers"
  end

  test "should create tracker" do
    sign_in_as @user
    visit pet_trackers_url(locale: I18n.default_locale, pet_id: @pet.id)
    click_on "New meal"

    fill_in "tracker_amount", with: @tracker.amount
    fill_in "tracker_brand", with: @tracker.brand
    fill_in "tracker_date", with: Time.use_zone(@user.timezone) { Date.current }
    fill_in "tracker_description", with: @tracker.description
    fill_in "tracker_feed_time", with: @tracker.feed_time
    select @tracker.food_type.capitalize, from: "tracker_food_type"
    choose "tracker_hungry_#{@tracker.hungry}", allow_label_click: true
    click_on "Add a record for #{@pet.petname.capitalize}"

    assert_text "Tracker was successfully created"
  end

  test "should update Tracker" do
    sign_in_as @user
    visit pet_trackers_url(locale: I18n.default_locale, pet_id: @pet.id)
    within "##{dom_id(@tracker)}" do
      find("a[href*='edit']").click
    end

    find("#come_back_time").execute_script("this.value = '10:00'")
    click_on "Add time"
    fill_in "tracker_left_amount", with: 5
    choose "Loves it", allow_label_click: true
    fill_in "tracker_note", with: "This is a test note."
    fill_in "tracker_weight", with: 5.5
    click_on "Save changes"

    assert_selector ".alert-message", text: "Tracker was successfully updated"
    @tracker.reload
    assert_equal "10:00, MyString", @tracker.come_back_to_eat # the fixture's old free text stays as a chip
    assert_equal "💕 Love it So Much", @tracker.love
  end

  test "should destroy Tracker" do
    sign_in_as @user
    visit pet_trackers_url(locale: I18n.default_locale, pet_id: @pet.id)
    assert_selector "##{dom_id(@tracker)}"
    accept_confirm do
      within "##{dom_id(@tracker)}" do
        find("a[data-turbo-method='delete']").click
      end
    end

    assert_selector ".alert-message", text: "Tracker was successfully destroyed"
    assert_no_selector "##{dom_id(@tracker)}"
  end
end
