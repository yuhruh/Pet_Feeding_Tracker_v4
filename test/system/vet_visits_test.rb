require "application_system_test_case"

class VetVisitsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @pet = pets(:one)
  end

  test "creating a vet visit with purpose and waiting time" do
    sign_in_as @user
    visit new_pet_vet_visit_url(locale: I18n.default_locale, pet_id: @pet.id)

    fill_in "When to see the vet", with: Date.today
    fill_in "Consultation Time (minutes)", with: 30
    fill_in "Waiting Time (minutes)", with: 10
    select "Vaccination", from: "Purpose of Visit"
    fill_in "Questions prepared to ask the vet", with: "Is this cat eating enough?"

    click_on "Save Prepared Questions"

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

    fill_in "Consultation Time (minutes)", with: 10
    fill_in "Waiting Time (minutes)", with: 30
    fill_in "Questions prepared to ask the vet", with: "Is this cat eating enough?"

    click_on "Save Prepared Questions"

    assert_text "must be less than or equal to the consultation time"
  end
end
