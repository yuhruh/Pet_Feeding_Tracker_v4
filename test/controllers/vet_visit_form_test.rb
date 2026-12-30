require "test_helper"

# The vet visit form (Prepare a visit, Edit): Questions, Purpose tiles, Vet and time, Shared with.
class VetVisitFormTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @member = users(:two)
    @pet = pets(:one)
    @visit = @pet.vet_visits.create!(visit_date: Date.new(2026, 7, 9), question: "How do I brush her teeth?", purpose: "vaccination",
                                     vet_name: "Dr. Chiu", consultation_time: 47, waiting_time: 15)
    @visit.members << @member
  end

  test "Prepare a visit shows the cards in order, with purpose tiles and an empty sharing list" do
    log_in_as(@owner)
    get new_pet_vet_visit_url(@pet, **L)

    assert_response :success
    assert_select "h1", text: /Prepare a visit/
    assert_select "a[href='#{pet_vet_visits_path(@pet, **L)}']", text: /vet visits/
    ids = css_select("#vet-visit-form section").map { |section| section["id"] }
    assert_equal %w[vet_visit_questions vet_visit_purpose vet_visit_details vet_visit_sharing], ids
    assert_select "#vet_visit_purpose input[type=radio][name='vet_visit[purpose]']", count: VetVisit.purposes.size
    assert_select "#vet_visit_purpose input[type=radio][checked]", count: 0
    assert_select "#vet_visit_purpose img[src*=note_icon]", count: 1
    assert_select "#vet_visit_purpose img", count: 1 # Checkup's 🩺 isn't the health check picture
    assert_select "#vet_visit_sharing ul li", count: 0
    assert_select "#vet_visit_sharing template li"
    assert_select "input[type=email][name='vet_visit[member_emails][]']"
    assert_select "input[type=submit][value='Save visit']"
  end

  test "Edit shows the saved purpose, times and the people it's shared with" do
    log_in_as(@owner)
    get edit_pet_vet_visit_url(@pet, @visit, **L)

    assert_select "#vet_visit_purpose_vaccination[checked]"
    assert_select "#vet_visit_consultation_time[value='47']"
    assert_select "#vet_visit_sharing ul li", text: /#{Regexp.escape(@member.email_address)}/
    assert_select "#vet_visit_sharing ul input[type=hidden][value='#{@member.email_address}']"
    assert_select "input[type=submit][value='Save changes']"
  end

  test "a member sees the question read-only and only the answer box" do
    log_in_as(@member)
    get edit_pet_vet_visit_url(@pet, @visit, **L)

    assert_response :success
    assert_select "#vet_visit_questions", text: /How do I brush her teeth\?/
    assert_select "textarea[name='vet_visit[question]']", count: 0
    assert_select "textarea[name='vet_visit[answer]']"
    assert_select "#vet_visit_purpose, #vet_visit_details, #vet_visit_sharing", count: 0
  end

  test "an address typed but not added still shares the visit, and a blank purpose clears it" do
    log_in_as(@owner)
    patch pet_vet_visit_url(@pet, @visit, **L), params: { vet_visit: { question: @visit.question, purpose: "", member_emails: [ @member.email_address, "" ] } }

    assert_redirected_to pet_vet_visits_url(@pet, **L)
    assert_nil @visit.reload.purpose
    assert_equal [ @member ], @visit.members.to_a
  end

  test "the vet is picked from the owner's recent vets, other cats' included, most recent first" do
    other_cat = Pet.create!(petname: "Momo", species: "cat", gender: "female", weight: 4, household: @pet.household)
    other_cat.vet_visits.create!(visit_date: Date.new(2026, 8, 1), question: "Shots?", vet_name: "24h ER - Dr. Chen")
    @pet.vet_visits.create!(visit_date: Date.new(2026, 1, 5), question: "Weight?", vet_name: "Dr. Lin")
    log_in_as(@owner)
    get edit_pet_vet_visit_url(@pet, @visit, **L)

    rows = css_select("#vet_choice label").map { |row| row.text.squish }
    assert_equal [ "24h ER - Dr. Chen last Aug 01", "Dr. Chiu last Jul 09", "Dr. Lin last Jan 05", "Someone else" ], rows
    assert_select "#vet_choice input[type=radio][value='Dr. Chiu'][checked]"
    assert_select "#vet_choice input[type=text][name='vet_visit[vet_name]'][disabled]"
    assert_select "#vet_choice input[type=hidden][name='vet_visit[vet_name]'][value='']"
  end

  test "with no vets yet, the vet is a plain box" do
    VetVisit.where(pet_id: Pet.owned_by(@owner).select(:id)).update_all(vet_name: nil)
    log_in_as(@owner)
    get new_pet_vet_visit_url(@pet, **L)

    assert_select "#vet_choice", count: 0
    assert_select "input[type=text][name='vet_visit[vet_name]']:not([disabled])"
  end

  test "another owner's vets aren't offered" do
    Pet.owned_by(@member).first&.vet_visits&.create!(visit_date: Date.today, question: "Hi?", vet_name: "Their own vet")
    log_in_as(@owner)
    get new_pet_vet_visit_url(@pet, **L)

    assert_no_match "Their own vet", response.body
  end
end
