require "test_helper"

# The optional note can be written while adding a meal, not only when editing it.
class NewMealNoteTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @pet = pets(:one)
    log_in_as(users(:one))
  end

  test "a note written with a new meal is saved and filled in on the edit form" do
    get new_pet_tracker_url(@pet, **L)
    assert_select "label[for=tracker_note]", text: "Note (optional)"
    assert_select "input[name='tracker[note]']:not([required]):not([value])"

    post pet_trackers_url(@pet, **L), params: { tracker: meal(note: "Vomited after eating") }
    tracker = @pet.trackers.order(:id).last
    assert_equal "Vomited after eating", tracker.note

    get edit_pet_tracker_url(@pet, tracker, **L)
    assert_select "input[name='tracker[note]'][value='Vomited after eating']", count: 1
  end

  test "a meal is saved without a note, and shows none in the list" do
    assert_difference -> { @pet.trackers.count } do
      post pet_trackers_url(@pet, **L), params: { tracker: meal(note: "") }
    end
    tracker = @pet.trackers.order(:id).last
    assert_includes Tracker.not_at_hotel, tracker
    get pet_trackers_url(@pet, **L)
    assert_select "#tracker_#{tracker.id} img[src*=note_icon]", count: 0
  end

  test "a meal's note is shown in the list after the note picture, as plain text" do
    post pet_trackers_url(@pet, **L), params: { tracker: meal(note: "Vomited <b>twice</b>") }
    tracker = @pet.trackers.order(:id).last
    get pet_trackers_url(@pet, **L)
    assert_select "#tracker_#{tracker.id}", text: /Vomited <b>twice<\/b>/
    assert_select "#tracker_#{tracker.id} img[src*=note_icon]"
  end

  test "the note is kept when the meal can't be saved" do
    assert_no_difference -> { Tracker.count } do
      post pet_trackers_url(@pet, **L), params: { tracker: meal(note: "Vomited after eating", food_type: "") }
    end
    assert_response :unprocessable_entity
    assert_select "input[name='tracker[note]'][value='Vomited after eating']"
  end

  private

    def meal(**changes)
      { date: Date.current, feed_time: "08:00", food_type: "wet", brand: "Ciao", description: "Tuna", amount: 40, hungry: Tracker.hungries.keys.first }.merge(changes)
    end
end
