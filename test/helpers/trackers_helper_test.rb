require "test_helper"

class TrackersHelperTest < ActionView::TestCase
  # pets(:one) belongs to users(:one), who is in Asia/Taipei:
  # 00:20 is stored as 16:20 UTC and 09:25 as 01:25 UTC.
  test "first occurrence of a food follows the local clock, not UTC" do
    pet = pets(:one)
    midnight_feed, morning_feed = Time.use_zone(pet.timezone) do
      %w[00:20 09:25].map do |time|
        pet.trackers.create!(date: "2026-05-01", feed_time: time, food_type: "wet", brand: "New Brand", description: "First Try", amount: 40)
      end
    end

    assert first_occurrence?(midnight_feed), "00:20 was the first feeding of this food that day"
    assert_not first_occurrence?(morning_feed)
  end

  test "come-back times read in the order they happened, counted from the meal time" do
    meal = Tracker.new(feed_time: "20:39", come_back_to_eat: "08:19, 21:13, 23:57")
    assert_equal %w[21:13 23:57 08:19], revisit_times(meal)

    meal.come_back_to_eat = "-"
    assert_equal %w[-], revisit_times(meal)

    meal.assign_attributes(feed_time: "00:16", come_back_to_eat: "2:14, 4:11, 6:46,")
    assert_equal %w[2:14 4:11 6:46], revisit_times(meal)

    meal.assign_attributes(feed_time: "12:45", come_back_to_eat: "later, 2:12, 21:29")
    assert_equal %w[21:29 2:12 later], revisit_times(meal)
  end

  test "a day heading shows wet and dry grams, only for the kinds eaten that day" do
    assert_equal "8 meals · wet 120.5 g · dry 20.4 g", strip_tags(day_total_line(count: 8, eaten: 140.9, wet: 120.5, dry: 20.4))
    assert_equal "2 meals · wet 30 g", strip_tags(day_total_line(count: 2, eaten: 30, wet: 30, dry: nil))
    assert_equal "1 meal · 12 g eaten", strip_tags(day_total_line(count: 1, eaten: 12, wet: nil, dry: nil))

    meals = [ Tracker.new(food_type: "Wet", total_ate_amount: 20), Tracker.new(food_type: "Kibble", total_ate_amount: 5),
              Tracker.new(food_type: "Freeze-Dried", total_ate_amount: 3), Tracker.new(food_type: "Other", total_ate_amount: 1) ]
    assert_equal({ count: 4, eaten: 29.0, wet: 20.0, dry: 8.0 }, day_totals_of(meals))
  end

  test "the favorite list says how a food compares with the usual score for its type" do
    favorite = { food_type: "kibble", score: 23.9, usual: 20.0, vs_usual: 3.9, favorite: true, only_of_type: false, count: 10, first_date: "2025/03/04" }
    below = favorite.merge(score: 17.7, vs_usual: -2.3, favorite: false, count: 24)
    newcomer = favorite.merge(score: 20.4, vs_usual: 0.4, favorite: false, count: 1)
    only_wet = favorite.merge(food_type: "wet", score: 24.1, usual: 24.1, vs_usual: -0.0, only_of_type: true, count: 6)

    assert_dom_equal '<div class="text-green-700 font-semibold">▲ 3.9 above the usual Kibble score (20.0)</div>', favorite_vs_usual(favorite)
    assert_dom_equal '<div class="text-orange-700">▼ 2.3 below the usual Kibble score (20.0)</div>', favorite_vs_usual(below)
    assert_dom_equal '<div class="text-gray-600">▲ 0.4 above the usual Kibble score (20.0)</div>', favorite_vs_usual(newcomer)
    assert_dom_equal '<div class="text-green-700 font-semibold">= the usual Wet score (24.1)</div>', favorite_vs_usual(only_wet)

    assert_equal "from 10 meals since 2025/03/04", favorite_meals_line(favorite)
    assert_equal "from 1 meal since 2025/03/04 · too few meals to tell", favorite_meals_line(newcomer)
    assert_equal "from 6 meals since 2025/03/04 · the only Wet food listed", favorite_meals_line(only_wet)
  end
end
