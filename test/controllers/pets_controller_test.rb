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
      assert_select "a[href=?]", new_pet_tracker_path(@pet, locale: :en), text: "Add record"
      assert_select "a[href=?] img[src*=plus_icon]", new_pet_tracker_path(@pet, locale: :en)
      assert_select "a[href=?]", edit_pet_path(@pet, locale: :en), text: "Edit"
      assert_select "form[action=?] button[data-turbo-confirm][aria-label=?]", pet_path(@pet, locale: :en),
                    "Delete #{@pet.petname} and all records…", text: "Delete…"
    end
  end

  test "the pet list without pets says pets and points to Add a pet" do
    users(:one).owned_pets.each(&:destroy!)
    get pets_url(locale: :en)

    assert_select "#cats-list h1", text: "My pets"
    assert_select "#pets li", text: /No pets yet/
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

  NATIVE_APP = { "User-Agent" => "Mozilla/5.0 (Linux; Android 14) Hotwire Native Android; Turbo Native Android" }.freeze

  test "a dog is called a dog: the list, its profile, and what saving says" do
    @pet.update!(species: "dog")
    get pets_url(locale: :en)
    assert_select "title", text: /Dog List/
    assert_select "#cats-list h1", text: "My dogs"
    assert_select "#cats-list p", text: /1 dog\z/
    assert_select "#cats-list a[href=?]", new_pet_path(locale: :en), text: /Add a dog/

    get pet_url(@pet, locale: :en)
    assert_select "#pet-profile p", text: /'s dog\z/
    assert_select "#pet-profile a[href=?]", pets_path(locale: :en), text: "Dogs"

    patch pet_url(@pet, locale: :en), params: { pet: { breed: "Shiba" } }
    assert_equal "Dog #{@pet.petname.capitalize} was successfully updated.", flash[:notice]
  end

  test "cats and dogs together are pets" do
    @pet.update!(species: "dog")
    @pet.household.pets.create!(petname: "Mochi", weight: 4, gender: "♀️ Female", species: "cat")
    get pets_url(locale: "zh-TW")
    assert_select "#cats-list h1", text: "我的寵物"

    get pets_url(locale: :en)
    assert_select "#cats-list h1", text: "My pets"
    assert_select "#cats-list p", text: /1 cat · 1 dog\z/
    get pet_url(@pet, locale: :en)
    assert_select "#pet-profile p", text: /'s dog\z/
  end

  test "the form asks species and gender with tiles, and saves them" do
    get new_pet_url(locale: :en)
    assert_select "input[type=radio][name='pet[species]']", count: 2
    assert_select "input[type=radio][name='pet[gender]']", count: 3
    assert_select "input[type=submit][value='Add pet']"

    assert_difference("Pet.count") do
      post pets_url(locale: :en), params: { pet: { petname: "Rex", species: "dog", gender: "♂️ Male", weight: 24 } }
    end
    assert_equal "Dog was successfully created.", flash[:notice]
    assert_equal [ "dog", "♂️ Male" ], Pet.last.values_at(:species, :gender)
  end

  test "in the Android app the pet pages have no back link of their own: the top bar has one" do
    get pet_url(@pet, locale: :en)
    assert_select "#pet-profile a[href=?]", pets_path(locale: :en), text: "Cats"
    get edit_pet_url(@pet, locale: :en)
    assert_select "a[href=?]", pet_path(@pet, locale: :en), text: /‹/

    get pet_url(@pet, locale: :en), headers: NATIVE_APP
    assert_select "#pet-profile a[href=?]", pets_path(locale: :en), count: 0
    assert_select "#pet-profile a[href=?]", edit_pet_path(@pet, locale: :en)
    get edit_pet_url(@pet, locale: :en), headers: NATIVE_APP
    assert_select "a", text: /‹/, count: 0
    get pets_url(locale: :en), headers: NATIVE_APP
    assert_select "button", text: "Test Native Bridge", count: 0
  end

  test "in the Android app the meal pages have no back link of their own either" do
    tracker = @pet.trackers.create!(date: Date.current, feed_time: "08:00", food_type: "wet", brand: "Ciao",
                                    description: "tuna", amount: 60)
    [ pet_tracker_url(@pet, tracker, locale: :en), edit_pet_tracker_url(@pet, tracker, locale: :en),
      new_pet_tracker_url(@pet, locale: :en) ].each do |url|
      get url
      assert_select "a[href^=?]", pet_trackers_path(@pet, locale: :en), text: /‹/, minimum: 1
      get url, headers: NATIVE_APP
      assert_select "a[href^=?]", pet_trackers_path(@pet, locale: :en), text: /‹/, count: 0
    end
  end

  test "only cats or only dogs: one list, and each photo has its species badge" do
    @pet.household.pets.create!(petname: "Tama", weight: 4, gender: "♀️ Female", species: "cat")
    get pets_url(locale: :en)
    assert_select "#pets ul", count: 1
    assert_select "#pets h2", text: "Cats"
    assert_select "#pets li [role=img][aria-label=Cat]", count: 2, text: "🐱"

    @pet.household.pets.update_all(species: "dog")
    get pets_url(locale: :en)
    assert_select "#pets h2", text: "Dogs"
    assert_select "#pets li [role=img][aria-label=Dog]", count: 2, text: "🐶"
  end

  test "cats and dogs: a group each, cats first, without photo badges" do
    rex = @pet.household.pets.create!(petname: "Rex", weight: 24, gender: "♂️ Male", species: "dog")
    get pets_url(locale: :en)

    assert_equal [ "🐱 Cats", "🐶 Dogs" ], css_select("#pets h2").map { |h2| h2.text.squish }
    assert_select "#pets-cat ##{ActionView::RecordIdentifier.dom_id(@pet)}"
    assert_select "#pets-dog ##{ActionView::RecordIdentifier.dom_id(rex)}"
    assert_select "#pets [role=img]", count: 0
  end

  test "with more than a page of pets, cats come first and dogs after, so each group stays together" do
    household = @pet.household
    dogs = 3.times.map { |n| household.pets.create!(petname: "Dog#{n}", weight: 9, gender: "♂️ Male", species: "dog") }
    cats = 3.times.map { |n| household.pets.create!(petname: "Cat#{n}", weight: 4, gender: "♀️ Female", species: "cat") }

    get pets_url(locale: :en)
    assert_equal [ @pet, *cats, dogs.first ].map { |pet| ActionView::RecordIdentifier.dom_id(pet) }, css_select("#pets li").map { |li| li["id"] }
    get pets_url(locale: :en, page: 2)
    assert_equal dogs.drop(1).map { |pet| ActionView::RecordIdentifier.dom_id(pet) }, css_select("#pets li").map { |li| li["id"] }
  end
end
