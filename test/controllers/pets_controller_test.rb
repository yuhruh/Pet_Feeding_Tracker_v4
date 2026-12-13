require "test_helper"

class PetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    log_in_as(users(:one))
    # @user = User.create(email_address: "example@email.com", password: "password", password_confirmation: "password", username: "John Doe", timezone: "Asia/Taiper")
    # post session_url, params: { email_address: @user.email_address, password: "password" }
    @pet = pets(:one)
  end

  test "should get index" do
    get pets_url
    assert_response :success
  end

  test "the cats list shows a row per cat with its summary and actions" do
    @pet.update!(birthday: Date.new(2023, 4, 21), weight: 3.8, breed: "Mixed")
    get pets_url(locale: :en)

    assert_select "#cats-list h1", text: "My cats"
    assert_select "#cats-list a[href=?]", new_pet_path(locale: :en), text: /Add a cat/
    assert_select "##{ActionView::RecordIdentifier.dom_id(@pet)}" do
      assert_select "a[href=?]", pet_path(@pet, locale: :en), text: /#{@pet.petname}/
      assert_select "a[href=?]", pet_path(@pet, locale: :en), text: /Mixed · \d+ y \d+ m · 3\.8 kg/
      assert_select "a[href=?]", new_pet_tracker_path(@pet, locale: :en), text: "+ Add record"
      assert_select "a[href=?]", edit_pet_path(@pet, locale: :en), text: "Edit"
      assert_select "form[action=?] button[data-turbo-confirm][aria-label=?]", pet_path(@pet, locale: :en),
                    "Delete #{@pet.petname} and all records…", text: "Delete…"
    end
  end

  test "the cats list without cats points to Add a cat" do
    users(:one).owned_pets.each(&:destroy!)
    get pets_url(locale: :en)

    assert_select "#pets li", text: /No cats yet/
    assert_select "#pets li a[href=?]", new_pet_path(locale: :en)
  end

  test "should get new" do
    get new_pet_url
    assert_response :success
  end

  test "should create pet" do
    assert_difference("Pet.count") do
      post pets_url, params: { pet: { birthday: @pet.birthday, breed: @pet.breed, gender: @pet.gender, petname: @pet.petname, weight: @pet.weight } }
    end

    assert_redirected_to pet_url(Pet.last, locale: I18n.default_locale)
  end

  test "should show pet" do
    get pet_url(@pet)
    assert_response :success
  end

  test "the profile lists details, record links and a separate delete row" do
    get pet_url(@pet, locale: :en)

    assert_select "#pet-profile h1", text: @pet.petname
    assert_select "#pet-profile p", text: "#{@pet.household.owner.username.split.map(&:capitalize).join(' ')}'s cat"
    assert_select "#pet-profile dl dt", text: "Weight"
    assert_select "#pet-profile dl dd", text: "9.99 kg"
    assert_select "#pet-profile dl dd", text: @pet.birthday.strftime("%Y-%m-%d")
    assert_select "#pet-profile a[href=?]", edit_pet_path(@pet, locale: :en), text: "Edit"
    assert_select "#pet-profile a[href=?]", pets_path(locale: :en), text: "Cats"
    [ pet_vet_visits_path(@pet, locale: :en), pet_medications_path(@pet, locale: :en), pet_kibble_prices_path(@pet, locale: :en) ].each do |path|
      assert_select "#pet-profile ul a[href=?]", path
    end
    assert_select "#pet-profile form[action=?] button[data-turbo-confirm]", pet_path(@pet, locale: :en),
                  text: "Delete #{@pet.petname} and all records…"
  end

  test "the profile shows Unknown for a missing birthday and leaves out the age" do
    @pet.update!(birthday: nil)
    get pet_url(@pet, locale: :en)

    assert_select "#pet-profile dl dd", text: "Unknown"
    assert_select "#pet-profile dl dt", text: "Age", count: 0
  end

  test "should get edit" do
    get edit_pet_url(@pet)
    assert_response :success
  end

  test "should update pet" do
    patch pet_url(@pet), params: { pet: { birthday: @pet.birthday, breed: @pet.breed, gender: @pet.gender, petname: @pet.petname, weight: @pet.weight } }
    assert_redirected_to pet_url(@pet, locale: I18n.default_locale)
  end

  test "should destroy pet" do
    assert_difference("Pet.count", -1) do
      delete pet_url(@pet)
    end

    assert_redirected_to pets_url
  end

  test "a new pet is a cat unless Dog is picked" do
    get new_pet_url
    assert_select "input[type=radio][name='pet[species]'][value=cat][checked]"
    assert_select "[data-species-choice-target=hint][data-species=dog].hidden"

    post pets_url, params: { pet: { petname: "Mochi", gender: "♀️ Female", weight: 4 } }
    assert Pet.last.cat?

    post pets_url, params: { pet: { petname: "Kuro", species: "dog", gender: "♂️ Male", weight: 12 } }
    assert Pet.last.dog?
  end

  test "changing a pet to a dog keeps it, and an unknown species is refused" do
    patch pet_url(@pet), params: { pet: { species: "dog" } }
    assert @pet.reload.dog?

    patch pet_url(@pet), params: { pet: { species: "hamster" } }
    assert_response :unprocessable_entity
    assert @pet.reload.dog?
  end
end
