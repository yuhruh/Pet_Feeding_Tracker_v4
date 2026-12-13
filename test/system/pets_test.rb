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
    find("div[data-target='btn-1']").click
    click_on "Add a cat"

    fill_in "Birthday", with: @pet.birthday
    fill_in "Breed", with: @pet.breed
    select "♂️ Male", from: "Gender"
    fill_in "Petname", with: "New Pet Name"
    fill_in "pet_weight", with: @pet.weight
    click_on "Add a cat"

    using_wait_time(5) do
      assert_selector ".alert-message", text: "Cat was successfully created"
    end
    visit pets_path
    assert_selector "h1", text: /#{@user.username}'s cat list/i
  end

  test "should update Pet" do
    sign_in_as @user
    visit pet_url(locale: I18n.default_locale, id: @pet.id)
    within("#pet-profile") { click_on "Edit" }

    fill_in "Birthday", with: @pet.birthday
    fill_in "Breed", with: @pet.breed
    select "♀️ Female", from: "Gender"
    fill_in "Petname", with: @pet.petname
    fill_in "pet_weight", with: @pet.weight
    click_on "Update #{@pet.petname.capitalize}'s profile"

    assert_selector "#pet-profile h1", text: @pet.petname
    assert_selector ".alert-message", text: "Cat #{@pet.petname.capitalize} was successfully updated"
    within("#pet-profile") { click_on "Cats" }
    assert_selector "h1", text: /#{@user.username}'s cat list/i
  end

  test "should destroy Pet" do
    sign_in_as @user
    visit pet_url(locale: I18n.default_locale, id: @pet.id)
    accept_confirm { click_on "Delete #{@pet.petname} and all records…" }

    assert_selector ".alert-message", text: "Cat #{@pet.petname} was successfully destroyed."
    assert_selector "h1", text: /#{@user.username}'s cat list/i
  end
end
