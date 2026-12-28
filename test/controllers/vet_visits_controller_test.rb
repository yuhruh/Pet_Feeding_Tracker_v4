require "test_helper"

class VetVisitsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:one)
    @non_owner = users(:two)
    @pet = pets(:one) # owned by userone
    @vet_visit = VetVisit.create!(
      pet: @pet,
      question: "What is my cat's weight trend?",
      visit_date: Date.today
    )
  end

  test "owner should get index" do
    log_in_as(@owner)
    get pet_vet_visits_url(@pet)
    assert_response :success
  end

  test "non-owner member should get index but only see shared visits" do
    @vet_visit.members << @non_owner
    log_in_as(@non_owner)
    get pet_vet_visits_url(@pet)
    assert_response :success
  end

  test "non-owner non-member should be redirected on index" do
    log_in_as(@non_owner)
    get pet_vet_visits_url(@pet)
    assert_redirected_to pets_url(locale: I18n.default_locale)
  end

  test "owner should get new" do
    log_in_as(@owner)
    get new_pet_vet_visit_url(@pet)
    assert_response :success
  end

  test "non-owner should be redirected on new" do
    log_in_as(@non_owner)
    get new_pet_vet_visit_url(@pet)
    assert_redirected_to pets_url(locale: I18n.default_locale)
  end

  test "owner should create vet_visit and sync members" do
    log_in_as(@owner)
    assert_difference("VetVisit.count") do
      post pet_vet_visits_url(@pet), params: {
        vet_visit: {
          question: "How often should I feed dry food?",
          visit_date: Date.today,
          member_emails: [ @non_owner.email_address ]
        }
      }
    end
    assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)

    new_visit = VetVisit.last
    assert_includes new_visit.members, @non_owner
  end

  test "owner should get edit" do
    log_in_as(@owner)
    get edit_pet_vet_visit_url(@pet, @vet_visit)
    assert_response :success
  end

  test "member should get edit" do
    @vet_visit.members << @non_owner
    log_in_as(@non_owner)
    get edit_pet_vet_visit_url(@pet, @vet_visit)
    assert_response :success
  end

  test "non-member non-owner should be redirected on edit" do
    log_in_as(@non_owner)
    get edit_pet_vet_visit_url(@pet, @vet_visit)
    assert_redirected_to pets_url(locale: I18n.default_locale)
  end

  test "a visit's address goes to the list for the owner and a member" do
    @vet_visit.members << @non_owner
    [ @owner, @non_owner ].each do |user|
      log_in_as(user)
      get pet_vet_visit_url(@pet, @vet_visit)
      assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)
      follow_redirect!
      assert_response :success
    end
  end

  test "a visit's address turns away someone it isn't shared with" do
    log_in_as(@non_owner)
    get pet_vet_visit_url(@pet, @vet_visit)
    assert_redirected_to pets_url(locale: I18n.default_locale)
    assert_equal I18n.t("vet_visits.unauthorized"), flash[:alert]
  end

  test "switching language after an edit that didn't save goes to the list in that language" do
    log_in_as(@owner)
    patch pet_vet_visit_url(@pet, @vet_visit), params: { vet_visit: { question: "" } }
    assert_response :unprocessable_entity
    link = pet_vet_visit_path(@pet, @vet_visit, locale: :ja)
    assert_select "a[href='#{link}']"

    get link
    assert_redirected_to pet_vet_visits_url(@pet, locale: :ja)
  end

  test "member can update answer but not question or visit details" do
    @vet_visit.members << @non_owner
    log_in_as(@non_owner)
    patch pet_vet_visit_url(@pet, @vet_visit), params: {
      vet_visit: {
        question: "Updated question?",
        answer: "This is the vet's answer.",
        vet_name: "Dr. Mallory",
        visit_date: Date.today - 1
      }
    }
    assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)
    @vet_visit.reload
    assert_equal "What is my cat's weight trend?", @vet_visit.question
    assert_equal "This is the vet's answer.", @vet_visit.answer
    assert_not_nil @vet_visit.answered_date
    assert_nil @vet_visit.vet_name
    assert_equal Date.today, @vet_visit.visit_date
  end

  test "member cannot overwrite details of visits not shared with them" do
    unshared = VetVisit.create!(pet: @pet, question: "Private question", visit_date: Date.today, vet_name: "Dr. Owner")
    @vet_visit.members << @non_owner
    log_in_as(@non_owner)
    patch pet_vet_visit_url(@pet, @vet_visit), params: {
      vet_visit: { answer: "Noted.", vet_name: "Dr. Mallory", purpose: "surgery" }
    }
    unshared.reload
    assert_equal "Dr. Owner", unshared.vet_name
    assert_nil unshared.purpose
  end

  test "owner can update question and visit details" do
    log_in_as(@owner)
    patch pet_vet_visit_url(@pet, @vet_visit), params: {
      vet_visit: { question: "Owner question?", vet_name: "Dr. Watson", purpose: "checkup" }
    }
    assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)
    @vet_visit.reload
    assert_equal "Owner question?", @vet_visit.question
    assert_equal "Dr. Watson", @vet_visit.vet_name
    assert_equal "checkup", @vet_visit.purpose
  end

  test "owner should destroy vet_visit" do
    log_in_as(@owner)
    assert_difference("VetVisit.count", -1) do
      delete pet_vet_visit_url(@pet, @vet_visit)
    end
    assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)
  end

  test "non-owner should not destroy vet_visit" do
    log_in_as(@non_owner)
    assert_no_difference("VetVisit.count") do
      delete pet_vet_visit_url(@pet, @vet_visit)
    end
    assert_redirected_to pets_url(locale: I18n.default_locale)
  end

  test "owner should batch update questions and answers" do
    log_in_as(@owner)
    patch batch_update_pet_vet_visits_url(@pet), params: {
      vet_visits: {
        @vet_visit.id => {
          question: "New bulk question?",
          answer: "New bulk answer."
        }
      }
    }
    assert_redirected_to pet_vet_visits_url(@pet)
    @vet_visit.reload
    assert_equal "New bulk question?", @vet_visit.question
    assert_equal "New bulk answer.", @vet_visit.answer
  end

  test "member should batch update answers but question update is ignored" do
    @vet_visit.members << @non_owner
    log_in_as(@non_owner)
    patch batch_update_pet_vet_visits_url(@pet), params: {
      vet_visits: {
        @vet_visit.id => {
          question: "Member changed question?",
          answer: "Member provided answer."
        }
      }
    }
    assert_redirected_to pet_vet_visits_url(@pet)
    @vet_visit.reload
    # Member answer is updated
    assert_equal "Member provided answer.", @vet_visit.answer
    # Member question change is ignored / not permitted
    assert_equal "What is my cat's weight trend?", @vet_visit.question
  end

  test "unauthorized user should not batch update" do
    log_in_as(@non_owner)
    patch batch_update_pet_vet_visits_url(@pet), params: {
      vet_visits: {
        @vet_visit.id => {
          answer: "Hacker answer."
        }
      }
    }
    # Turned away like on the list page, before anything about the pet is shown.
    assert_redirected_to pets_url
    assert_equal I18n.t("vet_visits.unauthorized"), flash[:alert]
    assert_not_includes response.body, @pet.petname
    @vet_visit.reload
    assert_nil @vet_visit.answer
  end

  test "unauthorized user is turned away from batch update even with made-up visit ids" do
    log_in_as(@non_owner)
    patch batch_update_pet_vet_visits_url(@pet), params: { vet_visits: { "999999" => { answer: "x" } } }
    assert_redirected_to pets_url
    assert_not_includes response.body, @pet.petname
  end

  test "member's batch update of a visit not shared with them changes nothing" do
    @vet_visit.members << @non_owner
    other_visit = VetVisit.create!(pet: @pet, question: "Private question?", visit_date: Date.today - 1)
    log_in_as(@non_owner)
    patch batch_update_pet_vet_visits_url(@pet), params: { vet_visits: { other_visit.id => { answer: "Not mine to answer." } } }
    assert_response :unprocessable_entity
    assert_not_includes response.body, "Private question?"
    assert_nil other_visit.reload.answer
  end

  test "owner can create vet_visit with vet_name and consultation_time" do
    log_in_as(@owner)
    assert_difference("VetVisit.count") do
      post pet_vet_visits_url(@pet), params: {
        vet_visit: {
          question: "New Question",
          visit_date: Date.today,
          vet_name: "Dr. Watson",
          consultation_time: 25
        }
      }
    end
    assert_redirected_to pet_vet_visits_url(@pet, locale: I18n.default_locale)
    assert_equal "Dr. Watson", VetVisit.last.vet_name
    assert_equal 25, VetVisit.last.consultation_time
  end

  test "owner can batch update vet_name and consultation_time" do
    log_in_as(@owner)
    patch batch_update_pet_vet_visits_url(@pet), params: {
      vet_visits: {
        @vet_visit.id => {
          vet_name: "Dr. Adams",
          consultation_time: 40
        }
      }
    }
    assert_redirected_to pet_vet_visits_url(@pet)
    @vet_visit.reload
    assert_equal "Dr. Adams", @vet_visit.vet_name
    assert_equal 40, @vet_visit.consultation_time
  end
end
