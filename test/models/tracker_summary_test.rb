require "test_helper"

class TrackerSummaryTest < ActiveSupport::TestCase
  setup do
    @pet = pets(:one)
    @pet.trackers.delete_all
  end

  def meal(date, time: "09:00", amount: 50, eaten: nil, score: nil, **attrs)
    left = eaten && amount - eaten
    tracker = @pet.trackers.create!(date: date, feed_time: time, food_type: "wet", brand: "Ciao", description: "Tuna cup",
                                    amount: amount, left_amount: left, total_ate_amount: eaten, come_back_to_eat: (eaten ? "10:00" : ""), **attrs)
    tracker.update_column(:favorite_score, score) if score
    tracker
  end

  test "today is on the user's clock, not the server's" do
    # 2026-12-18 17:00 UTC is already the 19th in Taipei.
    travel_to Time.utc(2026, 12, 18, 17, 0) do
      meal("2026-12-19", amount: 70, eaten: 45.2)
      meal("2026-12-18", amount: 60, eaten: 60)

      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_equal Date.new(2026, 12, 19), summary.today
      assert_equal 1, summary.meals_today
      assert_equal 45.2, summary.eaten_today
      assert_equal 70.0, summary.served_today
    end
  end

  test "counts today's meals still waiting for their revisits or leftover" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do
      meal("2026-12-18", amount: 20)               # nothing filled in yet
      meal("2026-12-18", amount: 70, eaten: 45)    # finished
      meal("2026-12-18", amount: 70, come_back_to_eat: "10:14") # back, no leftover yet

      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_equal 3, summary.meals_today
      assert_equal 2, summary.unfinished_today
      assert_equal 45.0, summary.eaten_today
      assert_equal 160.0, summary.served_today
    end
  end

  test "averages the finished meals' scores of the last 7 days and compares them with the 7 days before" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do
      meal("2026-12-18", eaten: 40, score: 30)
      meal("2026-12-12", eaten: 40, score: 20)      # 7th day back, still this week
      meal("2026-12-18", score: 50)                  # unfinished: not counted
      meal("2026-12-11", eaten: 40, score: 10)      # the week before
      meal("2026-12-05", eaten: 40, score: 20)
      meal("2026-12-04", eaten: 40, score: 99)      # older than both weeks

      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_equal 25.0, summary.week_score
      assert_equal 10.0, summary.week_score_change
    end
  end

  test "without meals in either week there is no score or change" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do
      meal("2026-12-18", eaten: 40, score: 30)
      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_equal 30.0, summary.week_score
      assert_nil summary.week_score_change

      @pet.trackers.delete_all
      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_nil summary.week_score
      assert_nil summary.latest_weight
      assert_nil summary.last_meal
      assert_equal 0, summary.meals_today
    end
  end

  test "the latest weight and the last meal go by the local feed time" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do
      meal("2026-12-15", weight: 7.38)
      # 00:20 Taipei is stored as 16:20 UTC the day before, but it is the earlier meal.
      Time.use_zone("Asia/Taipei") do
        meal("2026-12-17", time: "09:25", weight: 7.40)
        meal("2026-12-17", time: "00:20", weight: 7.10)
      end

      summary = TrackerSummary.new(@pet, "Asia/Taipei")
      assert_equal 7.40, summary.latest_weight.weight
      assert_equal 3, summary.total_meals
      assert_equal "09:25", summary.last_meal.feed_time.in_time_zone("Asia/Taipei").strftime("%H:%M")
    end
  end
end
