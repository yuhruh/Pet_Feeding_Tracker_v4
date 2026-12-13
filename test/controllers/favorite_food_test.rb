require "test_helper"

# Pins down the favorite-food list, so moving its logic into Pet cannot change it.
class FavoriteFoodTest < ActionDispatch::IntegrationTest
  setup do
    log_in_as(users(:one))
    @pet = pets(:one)
    @pet.trackers.destroy_all

    # Six days of the same kibble, eating a fifth more of the bowl each day:
    # meal scores 25, 28, 31, 34, 37, 40. The list keeps the five best-scored days.
    (1..6).each do |day|
      feed(date: "2026-09-0#{day}", food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27", left_amount: 60 - day * 10)
    end
    # A trailing count joins the same food, and a second feeding on one day counts once.
    feed(date: "2026-09-06", food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27 x2", hungry: "❌ No, not interested", love: "❌", left_amount: 50)
    # Full-width brackets around the count are handled too. Five comebacks: 50.
    feed(date: "2026-09-01", food_type: "Wet", brand: "Ciao", description: "Tuna（x3）", come_back_to_eat: "1:00, 2:00, 3:00, 4:00, 5:00")
    # Feedings with neither a hungry nor a love rating are left out.
    feed(date: "2026-09-02", food_type: "Wet", brand: "Inaba", description: "Chicken", hungry: nil, love: "")
  end

  test "groups foods, keeps each food's five best days, best food score first" do
    get favorite_food_pet_trackers_url(@pet, format: :json)
    assert_response :success

    foods = response.parsed_body
    assert_equal [ [ "wet", "ciao", "tuna" ], [ "kibble", "royal canin", "indoor 27" ] ],
                 foods.map { |f| f.values_at("food_type", "brand", "description") }

    kibble = foods.second
    assert_equal 7, kibble["count"]
    assert_equal %w[2026/09/06 2026/09/05 2026/09/04 2026/09/03 2026/09/02], kibble["results"].map { |r| r["date"] }
    assert_equal [ 40, 37, 34, 31, 28 ], kibble["results"].map { |r| r["favorite_score"] }
    assert_equal %w[id date result favorite_score], kibble["results"].first.keys
    assert_equal "2026/09/01", kibble["first_date"]
    assert_equal "2026/09/06", kibble["last_date"]

    # The only wet food is the usual wet food, and a favorite.
    tuna = foods.first
    assert_equal [ 50.0, 50.0, 0.0, true, true ], tuna.values_at("score", "usual", "vs_usual", "favorite", "only_of_type")
  end

  test "filters by food type" do
    get favorite_food_pet_trackers_url(@pet, format: :json, food_type: "Kibble")

    assert_equal [ "royal canin" ], response.parsed_body.map { |f| f["brand"] }
  end

  test "renders the page" do
    get favorite_food_pet_trackers_url(@pet)

    assert_response :success
    assert_match "royal canin", response.body
    assert_match "Food score: the average of all meals of this food", response.body
    assert_match "= the usual Wet score (50.0)", response.body
    assert_match "from 1 meal since 2026/09/01 · too few meals to tell · the only Wet food listed", response.body
    assert_match "from 7 meals since 2026/09/01 · the only Kibble food listed", response.body
  end

  private

  def feed(hungry: "💖 Yes, eat right away", love: "💕", **attrs)
    @pet.trackers.create!(hungry: hungry, love: love, amount: 50, left_amount: 0, **attrs)
  end
end
