require "application_system_test_case"

class DryFoodsTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @dry_food = dry_foods(:one)
  end

  test "visiting the index" do
    sign_in_as @user
    visit dry_foods_url
    assert_selector "h1", text: "Dry food storage"
    assert_selector "#dry_food_#{@dry_food.id}"
  end

  test "should create dry food, with a quick size" do
    sign_in_as @user
    visit dry_foods_url
    click_on "Add bag"

    assert_selector "h1", text: "Add a food bag"
    choose "Freeze-dried", allow_label_click: true
    fill_in "Brand", with: "汪喵星球"
    fill_in "Food", with: "凍乾主食餐 低敏鴨肉餐"
    click_on "1.5 kg"
    assert_field "Bag size", with: "1500"
    assert_selector "button[data-grams='1500'][aria-pressed=true]"
    fill_in "Bag size", with: "80"
    assert_no_selector "button[aria-pressed=true]"
    click_on "Add bag"

    assert_selector ".alert-message", text: "Dry food was successfully created"
    bag = DryFood.order(:id).last
    assert_equal [ "freeze_dried", "汪喵星球", 80 ], [ bag.food_type, bag.brand, bag.amount.to_i ]
    assert_selector "#dry_food_#{bag.id}", text: "Not fed from yet"
  end

  # test "should update Dry food" do
  #   visit dry_food_url(@dry_food)
  #   click_on "Edit this dry food", match: :first

  #   fill_in "User", with: @dry_food.user_id
  #   fill_in "Amount", with: @dry_food.amount
  #   fill_in "Average used amount", with: @dry_food.average_used_amount
  #   fill_in "Brand", with: @dry_food.brand
  #   fill_in "Days remaining", with: @dry_food.days_remaining
  #   fill_in "Description", with: @dry_food.description
  #   fill_in "Food type", with: @dry_food.food_type
  #   fill_in "Left amount", with: @dry_food.left_amount
  #   fill_in "Total ate amount", with: @dry_food.total_ate_amount
  #   fill_in "Used amount", with: @dry_food.used_amount
  #   click_on "Update Dry food"

  #   assert_text "Dry food was successfully updated"
  #   click_on "Back"
  # end

  test "should destroy Dry food" do
    sign_in_as @user
    visit dry_foods_url
    accept_confirm do
      click_on id: "delete_dry_food_#{@dry_food.id}"
      # find("#delete_dry_food_#{@dry_food.id}").click
    end

    assert_no_selector "#delete_dry_food_#{@dry_food.id}"
    assert_text "Dry food was successfully destroyed"
  end
end
