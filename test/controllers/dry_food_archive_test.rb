require "test_helper"

# Archiving a finished bag, undoing it, and buying it again from the Archived
# list (the restock page) or from "Bought before" on the Add bag page.
class DryFoodArchiveTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    log_in_as @user
    @household = dry_foods(:one).household
    @household.dry_foods.destroy_all
    @bag = @household.dry_foods.create!(brand: "Orijen", description: "Six Fish", food_type: "kibble", amount: 1800)
    @other = @household.dry_foods.create!(brand: "Farmina", description: "Tuna", food_type: "kibble", amount: 300)
  end

  test "archiving moves the bag from the cards into the Archived list, with Undo in the message" do
    patch archive_dry_food_url(@bag, locale: :en)

    assert_redirected_to dry_foods_url(locale: :en)
    assert @bag.reload.archived?
    follow_redirect!
    assert_select ".alert-message", text: /Orijen · Six Fish archived/ do
      assert_select "form[action='#{unarchive_dry_food_path(@bag, locale: :en)}'] button", text: "Undo"
    end
    assert_select "#dry_foods article", count: 1
    assert_select "#dry_food_storage p", text: /1 bag/
    assert_select "#archived_dry_foods summary", text: /Archived · 1/
    assert_select "#archived_dry_foods summary img[src*=archive_icon]", count: 1
    assert_select "#archived_dry_food_#{@bag.id}", text: /Orijen · Six Fish/ do
      assert_select "a[href='#{restock_dry_food_path(@bag, locale: :en)}']", text: /Buy again/
    end
  end

  test "Undo brings the bag back as it was" do
    @bag.update_columns(left_amount: 640)
    @bag.archive!

    patch unarchive_dry_food_url(@bag, locale: :en)

    assert_redirected_to dry_foods_url(locale: :en)
    assert_not @bag.reload.archived?
    assert_equal 640, @bag.left_amount
  end

  test "buy again opens the restock page for just the new bag, and brings the bag back" do
    @bag.update_columns(left_amount: 0)
    @bag.archive!

    get restock_dry_food_url(@bag, locale: :en)
    assert_select "h1", text: /Buy again/
    assert_select "#dry_food_amount[value='1800']"
    assert_select "input[type=number][name='dry_food[carried_over_amount]']", count: 0
    assert_select "p", text: /Last time: 1.8 kg/

    patch restock_dry_food_url(@bag, locale: :en), params: { dry_food: { amount: 2000, carried_over_amount: 0 } }

    assert_redirected_to dry_foods_url(locale: :en)
    @bag.reload
    assert_not @bag.archived?
    assert_equal 2000, @bag.left_amount
  end

  test "Add bag lists archived bags under Bought before" do
    @bag.archive!

    get new_dry_food_url(locale: :en)

    assert_select "#bought_before button#bought_before_dry_food_#{@bag.id}", text: /Orijen · Six Fish/ do |chip|
      assert_equal "1800", chip.first["data-grams"]
      assert_equal "kibble", chip.first["data-food-type"]
    end
    assert_select "#bought_before_dry_food_#{@other.id}", count: 0
  end

  test "saving a Bought before bag unchanged buys that bag again instead of adding a copy" do
    @bag.archive!

    assert_no_difference("DryFood.count") do
      post dry_foods_url(locale: :en), params: { dry_food: { bought_again_id: @bag.id, food_type: "kibble", brand: "Orijen", description: "Six Fish", amount: 1800 } }
    end

    assert_redirected_to dry_foods_url(locale: :en)
    assert_equal "Bought again: the bag is back in storage.", flash[:notice]
    assert_not @bag.reload.archived?
    assert_equal 1800, @bag.left_amount
  end

  test "a Bought before bag with a changed food is added as a new bag, and the old one stays archived" do
    @bag.archive!

    assert_difference("DryFood.count", 1) do
      post dry_foods_url(locale: :en), params: { dry_food: { bought_again_id: @bag.id, food_type: "kibble", brand: "Orijen", description: "Regional Red", amount: 1800 } }
    end

    assert @bag.reload.archived?
  end

  test "someone else's bag can't be archived or bought again" do
    stranger = users(:two)
    their_bag = Household.for_owner(stranger).dry_foods.create!(brand: "Theirs", description: "Duck", food_type: "kibble", amount: 300)
    their_bag.archive!

    patch unarchive_dry_food_url(their_bag, locale: :en)
    assert their_bag.reload.archived?

    assert_difference("DryFood.count", 1) do
      post dry_foods_url(locale: :en), params: { dry_food: { bought_again_id: their_bag.id, food_type: "kibble", brand: "Theirs", description: "Duck", amount: 300 } }
    end
    assert their_bag.reload.archived?
  end

  test "archived bags leave the meal form's bag list and the bags JSON" do
    @bag.archive!

    get dry_foods_url(locale: :en, format: :json)
    assert_equal [ @other.id ], response.parsed_body.map { |food| food["id"] }

    get new_pet_tracker_url(pets(:one), locale: :en)
    assert_select "select[name='tracker[dry_food_id]'] option[value='#{@other.id}']"
    assert_select "select[name='tracker[dry_food_id]'] option[value='#{@bag.id}']", count: 0
  end
end
