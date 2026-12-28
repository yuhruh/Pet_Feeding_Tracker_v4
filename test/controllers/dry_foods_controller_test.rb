require "test_helper"

class DryFoodsControllerTest < ActionDispatch::IntegrationTest
  setup do
    log_in_as(users(:one))
    @dry_food = dry_foods(:one)
  end

  test "should get index" do
    get dry_foods_url
    assert_response :success
  end

  test "should get new" do
    get new_dry_food_url
    assert_response :success
  end

  test "should create dry_food" do
    assert_difference("DryFood.count") do
      post dry_foods_url, params: { dry_food: { amount: @dry_food.amount, average_used_amount: @dry_food.average_used_amount, brand: @dry_food.brand, days_remaining: @dry_food.days_remaining, description: @dry_food.description, food_type: @dry_food.food_type, left_amount: @dry_food.left_amount, total_ate_amount: @dry_food.total_ate_amount, used_amount: @dry_food.used_amount } }
    end

    assert_redirected_to dry_foods_url
  end

  test "a bag's address goes to the list, and still gives the meal form its details" do
    get dry_food_url(@dry_food)
    assert_redirected_to dry_foods_url

    get dry_food_url(@dry_food, format: :json)
    assert_response :success
    assert_equal @dry_food.brand, response.parsed_body["brand"]
  end

  test "someone else's bag stays hidden at its address" do
    get dry_food_url(dry_foods(:two))
    assert_redirected_to dry_foods_url
    assert_equal I18n.t("dry_foods.not_found"), flash[:alert]
    get dry_food_url(dry_foods(:two), format: :json)
    assert_response :not_found
  end

  test "should destroy dry_food" do
    assert_difference("DryFood.count", -1) do
      delete dry_food_url(@dry_food)
    end

    assert_redirected_to dry_foods_url
  end

  # test "should update dry_food" do
  #   patch dry_food_url(@dry_food), params: { dry_food: { amount: @dry_food.amount, average_used_amount: @dry_food.average_used_amount, brand: @dry_food.brand, days_remaining: @dry_food.days_remaining, description: @dry_food.description, food_type: @dry_food.food_type, left_amount: @dry_food.left_amount, total_ate_amount: @dry_food.total_ate_amount, used_amount: @dry_food.used_amount } }
  #   assert_redirected_to dry_foods_url
  # end

  # test "should show dry_food" do
  #   get dry_food_url(@dry_food)
  #   assert_response :success
  # end

  # test "should get edit" do
  #   get edit_dry_food_url(@dry_food)
  #   assert_response :success
  # end

  test "the restock form fills in what the app thinks is left in the old bag" do
    @dry_food.update_columns(left_amount: 10)
    get restock_dry_food_url(@dry_food)

    assert_response :success
    assert_select "input[name='dry_food[carried_over_amount]'][value='10']"
  end

  test "restocking keeps what is left in the old bag" do
    patch restock_dry_food_url(@dry_food), params: { dry_food: { amount: 400, carried_over_amount: 10 } }

    assert_redirected_to dry_foods_url
    @dry_food.reload
    assert_equal 400, @dry_food.amount
    assert_equal 410, @dry_food.left_amount
  end

  test "a negative amount kept shows the form again" do
    patch restock_dry_food_url(@dry_food), params: { dry_food: { amount: 400, carried_over_amount: -1 } }

    assert_response :unprocessable_entity
    assert_equal 9.99, @dry_food.reload.left_amount
  end

  test "after a restock the next feeding records the bowl leftover and draws only the top-up" do
    pet = pets(:one)
    Tracker.where(dry_food: @dry_food).delete_all
    before = pet.trackers.create!(dry_food: @dry_food, food_type: "kibble", brand: "brand", description: "kibble",
                                  date: "2026-10-21", feed_time: "08:00", amount: 20)
    patch restock_dry_food_url(@dry_food), params: { dry_food: { amount: 400, carried_over_amount: 10 } }

    post pet_trackers_url(pet), params: { last_feeding_left_amount: "15.5",
                                          tracker: { dry_food_id: @dry_food.id, food_type: "kibble", brand: "brand", description: "kibble",
                                                     hungry: "eat_right_away", date: "2026-10-21", feed_time: "20:00", amount: 20 } }

    assert_equal 15.5, before.reload.left_amount
    assert_equal 405.5, @dry_food.reload.left_amount
  end
end
