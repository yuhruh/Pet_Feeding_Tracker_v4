require "test_helper"

# The vet visits list: a card per visit date with its details as chips, each question as a
# Q/A row, and "Edit all" text boxes (questions only for the owner).
class VetVisitsPageTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @member = users(:two)
    @pet = pets(:one)
    @pet.vet_visits.destroy_all
    @day = Date.new(2026, 7, 9)
    @brushing = @pet.vet_visits.create!(visit_date: @day, question: "How do I brush her teeth?", answer: "Start with a finger brush.",
                                        vet_name: "Dr. Chiu", purpose: "vaccination", consultation_time: 47, waiting_time: 15)
    @fur = @pet.vet_visits.create!(visit_date: @day, question: "Why is her belly bald?")
    @older = @pet.vet_visits.create!(visit_date: @day - 120, question: "Is 7 kg too heavy?", answer: "Keep it there.")
    @brushing.members << @member
  end

  test "the owner sees a card per visit, newest first, with chips, Q/A rows and the buttons" do
    log_in_as(@owner)
    get pet_vet_visits_url(@pet, **L)

    assert_response :success
    assert_select "h1", text: /Mystring's vet visits/i
    assert_select "a[href='#{new_pet_vet_visit_path(@pet, **L)}']", text: /Prepare a visit/
    assert_select "button", text: /Edit all/
    days = css_select("section[id^=day_vet_visit]").map { |section| section["id"] }
    assert_equal [ "day_vet_visit_#{@brushing.id}", "day_vet_visit_#{@older.id}" ], days

    day = "#day_vet_visit_#{@brushing.id}"
    assert_select day, text: /Dr\. Chiu/
    assert_select day, text: /Vaccination/
    assert_select day, text: /47 min/
    assert_select day, text: /waited 15 min/
    assert_select "#{day} img[src*=vet_and_petpals_icon]", count: 1
    assert_select "#{day} img[src*=question_icon]", count: 2
    assert_select "button img[src*=edit_pencil_icon]", count: 1
    assert_select "#{day} img[src*=timer_icon]", count: 1
    assert_select "#{day} img[src*=sand_icon]", count: 1
    assert_select "##{dom_id(@brushing)}", text: /How do I brush her teeth\?.*Start with a finger brush\./m
    assert_select "##{dom_id(@brushing)}", text: /Shared with #{@member.email_address}/
    assert_select "##{dom_id(@fur)}", text: /No answer yet/
    assert_select "##{dom_id(@fur)} a[href='#{edit_pet_vet_visit_path(@pet, @fur, **L)}']", text: "Edit"
    assert_select "##{dom_id(@fur)} a[data-turbo-method=delete]", text: "Delete"
    assert_select "##{dom_id(@fur)} textarea[name='vet_visits[#{@fur.id}][question]']"
    assert_select "##{dom_id(@fur)} textarea[name='vet_visits[#{@fur.id}][answer]']"
    assert_select "input[type=date][name='vet_visits[#{@brushing.id}][visit_date]']"
    assert_select "input[type=submit][value='Save all changes']"
  end

  test "a member sees only what's shared with them, and Edit all offers only the answers" do
    log_in_as(@member)
    get pet_vet_visits_url(@pet, **L)

    assert_response :success
    assert_select "##{dom_id(@brushing)}"
    assert_select "##{dom_id(@fur)}", count: 0
    assert_select "a[href='#{new_pet_vet_visit_path(@pet, **L)}']", count: 0
    assert_select "#vet_visits a[data-turbo-method=delete]", count: 0
    assert_select "textarea[name='vet_visits[#{@brushing.id}][answer]']"
    assert_select "textarea[name='vet_visits[#{@brushing.id}][question]']", count: 0
    assert_select "input[type=date]", count: 0
    assert_select "##{dom_id(@brushing)}", text: /Shared with/, count: 0, message: "other people's addresses stay with the owner"
  end

  test "no visits yet" do
    @pet.vet_visits.destroy_all
    log_in_as(@owner)
    get pet_vet_visits_url(@pet, **L)

    assert_select "#vet_visits", text: /No vet visits/
    assert_select "button", text: /Edit all/, count: 0
    assert_select "input[type=submit]", count: 0
  end
end
