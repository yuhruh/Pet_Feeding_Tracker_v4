require "application_system_test_case"

class VetVisitsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @pet = pets(:one)
  end

  test "creating a vet visit with purpose and waiting time" do
    sign_in_as @user
    visit new_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id)

    fill_in "When", with: Date.today
    fill_in "Time with the vet", with: 30
    fill_in "Of that, waiting", with: 10
    find("label", text: "Vaccination").click
    fill_in "Questions to ask", with: "Is this cat eating enough?"

    click_on "Save visit"

    assert_text "Vaccination"
    assert_text "30 min"
    assert_text "waited 10 min"
    assert_text "Waiting time is included in the total consultation time above."
    assert_text "No answer yet"

    # Edit all: every answer at once, one save
    visit_record = @pet.vet_visits.order(:id).last
    click_on "Edit all"
    fill_in "vet_visits_#{visit_record.id}_answer", with: "Yes, she eats enough."
    click_on "Save all changes"
    assert_no_text "No answer yet"
    assert_text "Yes, she eats enough."
    assert_equal "Yes, she eats enough.", visit_record.reload.answer
  end

  test "waiting time greater than consultation time shows a validation error" do
    sign_in_as @user
    visit new_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id)

    fill_in "When", with: Date.today
    fill_in "Time with the vet", with: 10
    fill_in "Of that, waiting", with: 30
    fill_in "Questions to ask", with: "Is this cat eating enough?"

    click_on "Save visit"

    assert_text "must be less than or equal to the consultation time"
  end

  test "sharing rows: Add makes a row, Remove takes it away, and tapping the chosen purpose clears it" do
    other = users(:two)
    visit_record = @pet.vet_visits.create!(visit_date: Date.today, question: "Teeth?", purpose: "dental_cleaning")
    sign_in_as @user
    visit edit_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id, id: visit_record.id)

    within "#vet_visit_sharing" do
      fill_in "Their email", with: other.email_address
      click_on "Add"
      assert_selector "li", text: other.email_address
      assert_field "Their email", with: ""
      fill_in "Their email", with: "someone@example.com"
      click_on "Add"
      within("li", text: "someone@example.com") { click_on "Remove" }
      assert_no_selector "li", text: "someone@example.com"
    end

    find("label", text: "Dental").click # chosen already: clears it
    click_on "Save changes"

    assert_current_path pet_vet_visits_path(locale: I18n.default_locale, pet_id: @pet.id) # saved: back on the list
    assert_text "Teeth?"
    visit_record.reload
    assert_equal [ other ], visit_record.members.to_a
    assert_nil visit_record.purpose
  end

  test "choosing a past vet, or Someone else for a new one" do
    @pet.vet_visits.create!(visit_date: Date.today - 30, question: "Teeth?", vet_name: "Dr. Chiu")
    visit_record = @pet.vet_visits.create!(visit_date: Date.today, question: "Limping?")
    sign_in_as @user
    visit edit_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id, id: visit_record.id)

    within "#vet_choice" do
      assert_no_selector "#vet_visit_vet_name" # hidden until "Someone else"
      choose "Someone else"
      find("#vet_visit_vet_name").set("24h ER - Dr. Chen")
    end
    click_on "Save changes"
    assert_current_path pet_vet_visits_path(locale: I18n.default_locale, pet_id: @pet.id) # saved: back on the list
    assert_text "Limping?"
    assert_equal "24h ER - Dr. Chen", visit_record.reload.vet_name

    visit edit_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id, id: visit_record.id)
    within("#vet_choice") { choose "Dr. Chiu" }
    click_on "Save changes"
    assert_current_path pet_vet_visits_path(locale: I18n.default_locale, pet_id: @pet.id) # saved: back on the list
    assert_text "Limping?"
    assert_equal "Dr. Chiu", visit_record.reload.vet_name
  end
end
