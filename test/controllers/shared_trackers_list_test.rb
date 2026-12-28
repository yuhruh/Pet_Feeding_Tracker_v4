require "test_helper"

# The public share link lists meals like the trackers page, one group per day, with
# nothing to open or change, and nothing it didn't show before.
class SharedTrackersListTest < ActionDispatch::IntegrationTest
  setup do
    @pet = pets(:one)
    @pet.trackers.delete_all
    today = Time.current.in_time_zone(@pet.timezone).to_date
    # A meal typed as 08:00 means the owner's clock, whichever zone the test before left on.
    Time.use_zone(@pet.timezone) do
      @meal = @pet.trackers.create!(date: today, feed_time: "08:00", food_type: "wet", brand: "Ciao", description: "Tuna", amount: 60, left_amount: 5, total_ate_amount: 55,
                                    hungry: "eat_right_away", love: "💕 Love it So Much", come_back_to_eat: "10:30", weight: 4.6, note: "messy eater")
      @unfinished = @pet.trackers.create!(date: today - 1, feed_time: "09:00", food_type: "kibble", brand: "Ziwi", description: "Lamb", amount: 30)
    end
  end

  test "meals are grouped by day and show what was fed, eaten and noted" do
    get shared_pet_trackers_url(share_token: @pet.share_token, locale: :en)
    assert_response :success
    assert_select "table", count: 0
    assert_select "#shared_meals h2", count: 2
    assert_select "#tracker_#{@meal.id}", text: /08:00.*ciao.*tuna.*55.*60.*10:30.*4\.6 kg.*messy eater/m
    assert_select "#tracker_#{@unfinished.id}", text: /09:00.*ziwi.*lamb/m
  end

  test "nothing opens, changes or deletes a meal, and the favorite score stays private" do
    get shared_pet_trackers_url(share_token: @pet.share_token, locale: :en)
    assert_select "#shared_meals a", count: 0
    assert_select "#shared_meals input", count: 0
    assert_select "#shared_meals [title='#{I18n.t("trackers.tracker.favorite_score")}']", count: 0
  end
end
