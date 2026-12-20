require "application_system_test_case"

class PetsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @pet = pets(:one)
  end

  test "visiting the index" do
    sign_in_as @user
  end

  test "should create pet" do
    sign_in_as @user
    find(".btn[data-target='nav-account']").click
    within("#nav-account") { click_on "My cats" }
    click_on "Add a cat", match: :first

    fill_in "Birthday", with: @pet.birthday
    fill_in "Breed", with: @pet.breed
    find("label", text: "Dog").click
    assert_text "Monthly food prices show dog food only."
    find("label", text: "Male").click
    fill_in "pet_petname", with: "New Pet Name"
    fill_in "pet_weight", with: @pet.weight
    click_on "Add pet"

    using_wait_time(5) do
      assert_selector ".alert-message", text: "Dog was successfully created"
    end
    assert_text "'s dog"
    visit pets_path
    assert_selector "h1", text: /my pets/i
  end

  test "should update Pet" do
    sign_in_as @user
    visit pet_url(locale: I18n.default_locale, id: @pet.id)
    within("#pet-profile") { click_on "Edit" }

    fill_in "Birthday", with: @pet.birthday
    fill_in "Breed", with: @pet.breed
    find("label", text: "Female").click
    fill_in "pet_petname", with: @pet.petname
    fill_in "pet_weight", with: @pet.weight
    click_on "Save changes"

    assert_selector "#pet-profile h1", text: @pet.petname
    assert_selector ".alert-message", text: "Cat #{@pet.petname.capitalize} was successfully updated"
    within("#pet-profile") { click_on "Cats" }
    assert_selector "h1", text: /my cats/i
  end

  test "should destroy Pet" do
    sign_in_as @user
    visit pet_url(locale: I18n.default_locale, id: @pet.id)
    accept_confirm { click_on "Delete #{@pet.petname} and all records…" }

    assert_selector ".alert-message", text: "Cat #{@pet.petname} was successfully destroyed."
    assert_selector "h1", text: "My pets" # no pets left
  end
end
