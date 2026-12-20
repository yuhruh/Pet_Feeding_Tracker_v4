require "test_helper"

class CareSpotsControllerTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @household = households(:one)
    @box = @household.care_spots.create!(kind: :litter_box, position: 0)
    @bowl = @household.care_spots.create!(kind: :water_bowl, position: 1)
    log_in_as(@owner)
  end

  def ids_in_order = @household.care_spots.active.pluck(:id)

  test "the owner adds, renames, turns a bowl into a fountain, reorders and removes spots" do
    post household_care_spots_url(**L), params: { care_spot: { name: "Upstairs box", kind: "litter_box" } }
    upstairs = @household.care_spots.find_by!(name: "Upstairs box")
    assert_equal [ @box.id, @bowl.id, upstairs.id ], ids_in_order

    patch household_care_spot_url(@bowl, **L), params: { care_spot: { name: "Kitchen fountain", kind: "water_fountain" } }
    assert_equal [ "Kitchen fountain", "water_fountain" ], [ @bowl.reload.name, @bowl.kind ]
    patch household_care_spot_url(@box, **L), params: { care_spot: { kind: "water_bowl" } }
    assert @box.reload.litter_box?, "a litter box stays a litter box"

    patch move_household_care_spot_url(upstairs, **L), params: { direction: "up" }
    assert_equal [ @box.id, upstairs.id, @bowl.id ], ids_in_order
    patch move_household_care_spot_url(@box, **L), params: { direction: "up" }
    assert_equal [ @box.id, upstairs.id, @bowl.id ], ids_in_order, "the first stays first"

    CareEvent.create!(kind: :litter, care_spot: upstairs, actions: [ "scooped" ], actor: @owner, occurred_at: 1.hour.ago)
    delete household_care_spot_url(upstairs, **L)
    assert upstairs.reload.archived_at
    assert_equal [ @box.id, @bowl.id ], ids_in_order
    get today_url(**L)
    assert_select "##{ActionView::RecordIdentifier.dom_id(upstairs)}", count: 0
    assert_select "ol li", text: /Upstairs box: scooped/, message: "past records keep its name"
  end

  test "Today shows a renamed spot and a fountain's filter button" do
    @bowl.update!(kind: :water_fountain, name: "Kitchen fountain")
    get today_url(**L)
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl)}", text: /Kitchen fountain/
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl)} button", text: "🔄 Filter changed"
    assert_select "##{ActionView::RecordIdentifier.dom_id(@box)}", text: /Litter box/
  end

  test "a caregiver or another owner can't change the spots" do
    mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                       password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: mom, role: :caregiver)
    log_in_as(mom)
    delete household_care_spot_url(@box, **L)
    assert_nil @box.reload.archived_at

    log_in_as(users(:two))
    delete household_care_spot_url(@box, **L)
    assert_response :not_found
    assert_nil @box.reload.archived_at
  end

  test "the household page lists each spot with its reminders and links to its own page" do
    @bowl.care_routines.create!(action: "refilled", every_hours: 48, started_on: Date.current)
    get household_url(**L)
    assert_select "#care_spots li##{ActionView::RecordIdentifier.dom_id(@box)} a[href=?]", edit_household_care_spot_path(@box, **L), text: /Litter box/
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl, :routines)}", text: /💧 Every 2 days/
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl, :routines)}", text: /🧽 Off/
    assert_select "#add_care_spot[href=?]", new_household_care_spot_path(**L)
  end

  test "a spot's page: name, bowl or fountain, a reminder per job, its order and Remove" do
    get edit_household_care_spot_url(@bowl, **L)
    assert_response :success
    assert_select "h1", text: /Water bowl/
    assert_select "input[type=radio][name='care_spot[kind]']", 2
    assert_select "input[type=radio][value=water_bowl][checked]"
    assert_select "select[name$='[every]']", 2
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl, :order)}", text: /2 of 2/
    assert_select "##{ActionView::RecordIdentifier.dom_id(@bowl, :order)} form", 1, "only Move up for the last one"
    assert_select "button[type=submit][form=care_spot_form]", text: "Save"

    get edit_household_care_spot_url(@box, **L)
    assert_select "input[type=radio][name='care_spot[kind]']", 0, "a litter box stays a litter box"
    assert_select "select[name$='[every]']", 3
  end

  test "moving a spot comes back to its page; saving goes back to the household" do
    patch move_household_care_spot_url(@bowl, **L), params: { direction: "up" }
    assert_redirected_to edit_household_care_spot_url(@bowl, **L)
    assert_equal [ @bowl.id, @box.id ], ids_in_order

    patch household_care_spot_url(@bowl, **L), params: { care_spot: { name: "Kitchen" } }
    assert_redirected_to household_url(anchor: "care_spots", **L)
    patch household_care_spot_url(@bowl, **L), params: { care_spot: { name: "x" * 41 } }
    assert_redirected_to edit_household_care_spot_url(@bowl, **L)
    assert_equal "Kitchen", @bowl.reload.name
  end

  test "the Add page picks a kind and comes back with what went wrong" do
    get new_household_care_spot_url(**L)
    assert_select "input[type=radio][name='care_spot[kind]']", 3
    assert_select "input[type=radio][value=litter_box][checked]"
    assert_select "select[name$='[every]']", 0, "reminders are set on the spot's own page"

    assert_no_difference -> { @household.care_spots.count } do
      post household_care_spots_url(**L), params: { care_spot: { name: "x" * 41, kind: "water_fountain" } }
    end
    assert_response :unprocessable_entity
    assert_select "input[type=radio][value=water_fountain][checked]"
  end

  test "another owner can't open a spot's page" do
    log_in_as(users(:two))
    get edit_household_care_spot_url(@box, **L)
    assert_response :not_found
  end
end
