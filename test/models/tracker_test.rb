require "test_helper"

class TrackerTest < ActiveSupport::TestCase
  test "feed_time_offset uses the zone's offset on 2000-01-01, the date Rails stores times on" do
    assert_equal 8 * 3600, Tracker.feed_time_offset("Asia/Taipei")
    assert_equal(-5 * 3600, Tracker.feed_time_offset("America/New_York"))
    assert_equal 5 * 3600 + 30 * 60, Tracker.feed_time_offset("Asia/Kolkata")
    assert_equal 5 * 3600 + 45 * 60, Tracker.feed_time_offset("Asia/Kathmandu")
    assert_equal 11 * 3600, Tracker.feed_time_offset("Australia/Sydney")
  end

  test "unknown or crafted zones fall back to UTC and never reach the SQL" do
    [ "Asia/Taipei') DESC; DROP TABLE users; --", "Not/AZone", "", nil ].each do |zone|
      assert_equal 0, Tracker.feed_time_offset(zone), "unexpected offset for #{zone.inspect}"
      assert_no_match(/DROP|AZone/, Tracker.local_feed_time_sql(zone))
    end
  end

  test "ordering by local_feed_time_sql follows the local clock, including past midnight" do
    pet = pets(:one)
    %w[Asia/Taipei America/New_York Asia/Kolkata Australia/Sydney].each do |zone|
      ids = Time.use_zone(zone) do
        %w[09:25 00:20 23:50 12:00].map do |time|
          pet.trackers.create!(date: "2026-05-01", feed_time: time, food_type: "wet", brand: "Ciao", description: "Tuna", amount: 40).id
        end
      end
      sorted = Tracker.where(id: ids).order(Arel.sql("#{Tracker.local_feed_time_sql(zone)} DESC"))
      local_times = sorted.map { |t| t.feed_time.in_time_zone(zone).strftime("%H:%M") }
      assert_equal %w[23:50 12:00 09:25 00:20], local_times, "wrong order for #{zone}"
    end
  end

  # Out of 50: hungry 10, love 15, the share of the bowl eaten 15, comebacks 2 each up to 5.
  test "a meal's favorite score follows the hungry and love ratings, the share eaten and the comebacks" do
    assert_equal 40, meal.favorite_score, "loved and ate it all"
    assert_equal 36, meal(left_amount: 30).favorite_score, "ate 70%: 10 + 15 + 10.5"
    assert_equal 26, meal(left_amount: 95).favorite_score, "ate 5%: 10 + 15 + 0.75"
    assert_equal 25, meal(hungry: "🔺 No, not really. Ate A Little", love: "🔺", left_amount: 0).favorite_score
    assert_equal 12, meal(hungry: "❌ No, not interested", love: "❌", left_amount: 90,
                          come_back_to_eat: "1:00, 2:00, 3:00, 4:00, 5:00, 6:00, 7:00, 8:00").favorite_score,
                 "ate 10% and came back 8 times: 1.5 + 5 × 2"
    assert_equal 35, meal(left_amount: nil, come_back_to_eat: "11:00").favorite_score, "an unknown leftover counts as half eaten: 10 + 15 + 7.5 + 2"
  end

  test "an unrated meal scores 0 and has no result" do
    tracker = meal(love: "")

    assert_equal 0, tracker.favorite_score
    assert_nil tracker.result
  end

  test "result shows the hungry and love emoji" do
    assert_equal "💖 - 💕", meal.result
    assert_equal "❌ - 🔺", meal(hungry: "❌ No, not interested", love: "🔺 So So").result
  end

  test "the comeback count follows come_back_to_eat" do
    assert_equal 0, meal(come_back_to_eat: "-").frequency
    assert_equal 2, meal(come_back_to_eat: "11:31, 17:53, ").frequency
    assert_equal 3, meal(come_back_to_eat: "1:00,2:00, 3:00").frequency
  end

  test "editing a meal rescores it" do
    tracker = meal(left_amount: nil)
    tracker.update!(left_amount: 0, come_back_to_eat: "12:00, 15:00")

    assert_equal 2, tracker.frequency
    assert_equal 44, tracker.favorite_score
  end

  test "hotel notes are matched in any case" do
    pet = pets(:one)
    hotel = meal(note: "Stayed at the Cat HOTEL")
    boarding = meal(note: "貓旅館 day 2")
    home = meal(note: "at home")
    no_note = meal(note: nil)

    assert_equal [ hotel, boarding ].map(&:id).sort, pet.trackers.where(id: [ hotel, boarding, home, no_note ]).at_hotel.ids.sort
    assert_equal [ home, no_note ].map(&:id).sort, pet.trackers.where(id: [ hotel, boarding, home, no_note ]).not_at_hotel.ids.sort
  end

  private

  def meal(**attrs)
    pets(:one).trackers.create!(date: "2026-05-01", food_type: "wet", brand: "Ciao", description: "Tuna", amount: 100,
                                left_amount: 0, hungry: "💖 Yes, eat right away", love: "💕 Love it So Much", **attrs)
  end
end
