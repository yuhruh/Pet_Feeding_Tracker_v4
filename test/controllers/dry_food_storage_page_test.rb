require "test_helper"

# The storage list's cards and the Add a food bag form.
class DryFoodStoragePageTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    log_in_as @user
    @household = dry_foods(:one).household
    @household.dry_foods.destroy_all
    @today = Time.current.in_time_zone(@user.timezone.presence || "UTC").to_date
  end

  def bag(brand, days:, amount: 300, left: 100, used: 200, per_day: 20, type: "kibble")
    @household.dry_foods.create!(brand: brand, description: "Duck", food_type: type, amount: amount).tap do |food|
      food.update_columns(left_amount: left, total_ate_amount: used, average_used_amount: per_day, days_remaining: days && @today + days)
    end
  end

  test "bags are listed soonest to run out first, coloured by days left, with Today / Tomorrow and a date" do
    later = bag("Later", days: 34, amount: 1237, left: 1080.2, used: 156.8, per_day: 31.36)
    soon = bag("Soon", days: 1, amount: 80, left: 28.5, used: 58, per_day: 14.5, type: "freeze_dried")
    week = bag("Week", days: 6)
    fresh = bag("Fresh", days: nil, left: 300, used: 0, per_day: 0)
    today = bag("Today", days: 0, left: 5)

    get dry_foods_url(locale: :en)

    assert_equal [ today, soon, week, later, fresh ].map { |food| "dry_food_#{food.id}" }, css_select("#dry_foods article").map { |card| card["id"] }
    assert_select "h1", text: /Dry food storage/
    assert_select "#dry_food_storage p", text: /5 bags · 2 running low/

    assert_select "#dry_food_#{soon.id}[data-level=red]" do
      assert_select "h2", text: /Soon · Duck/
      assert_select "h2 img[src*=freeze_dried_icon]"
      assert_select "p", text: "Freeze-dried · bag 80 g"
      assert_select "b", text: "29 g"
      assert_select "[role=img][aria-label='36% left'] .bg-red-500"
      assert_select "dd", text: "15 g"
      assert_select "dd", text: "58 g"
      assert_select "dd.text-red-600", text: "Tomorrow"
      assert_select "a[href=?]", restock_dry_food_path(soon, locale: :en), text: /Restock/
    end
    assert_select "#dry_food_#{today.id} dd", text: "Today"
    assert_select "#dry_food_#{week.id}[data-level=amber] dd.text-amber-600", text: I18n.l(@today + 6, format: "%-d %b")
    assert_select "#dry_food_#{later.id}[data-level=green] b", text: "1.08 kg"
    assert_select "#dry_food_#{fresh.id}[data-level=none] dd", text: "Not fed from yet"
    assert_select "#delete_dry_food_#{soon.id}[data-turbo-method=delete][data-turbo-confirm]"
  end

  test "an empty storage list says so and offers Add bag" do
    get dry_foods_url(locale: :en)
    assert_select "#dry_foods article", 0
    assert_select "#dry_food_storage", text: /No food bags yet/
    assert_select "#dry_food_storage a[href=?]", new_dry_food_path(locale: :en), count: 2
  end

  test "the form: type buttons, brand, food with its hint, bag size with quick sizes" do
    get new_dry_food_url(locale: :en)
    assert_select "h1", text: "Add a food bag"
    assert_select "input[type=radio][name='dry_food[food_type]']", 2
    %w[brand description amount].each { |name| assert_select "input[name='dry_food[#{name}]'][required]" }
    assert_select "#dry_food_description_hint"
    assert_equal [ "300 g", "1 kg", "1.5 kg", "2 kg", "3 lb" ], css_select("button[data-grams]").map { |b| b.text.strip }
    assert_select "button[type=submit][form=dry-food-form]", text: "Add bag"
  end

  test "a new bag needs a type, brand, food and a size above 0, and says what's missing" do
    assert_no_difference("DryFood.count") do
      post dry_foods_url(locale: :en), params: { dry_food: { brand: "", description: "", amount: 0 } }
    end
    assert_response :unprocessable_entity
    assert_select "#dry-food-form p.text-red-600", minimum: 4
  end
end
