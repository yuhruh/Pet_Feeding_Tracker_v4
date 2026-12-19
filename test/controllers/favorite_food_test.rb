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

  test "renders the page: a group per food type with its usual score, best food first" do
    get favorite_food_pet_trackers_url(@pet)

    assert_response :success
    assert_select "h1", "#{@pet.petname.capitalize}'s favorite foods"
    assert_equal [ "favorite_wet", "favorite_kibble" ], css_select("#favorite_foods section").map { |section| section["id"] }
    assert_select "#favorite_wet h2", text: /Wet\s+· 1 food/
    kibble_usual = format("%.1f", @pet.favorite_foods.find { |food| food[:food_type] == "kibble" }[:usual])
    assert_select "#favorite_kibble h2 + span b", kibble_usual
    assert_select "#favorite_kibble details summary", text: /royal canin/i
    # Each food: its score, how it compares with usual (the full sentence as the title), a bar.
    assert_select "#favorite_wet [title='= the usual Wet score (50.0)']", "="
    assert_select "#favorite_wet [role=img][aria-label='Score 50.0 out of 50; usual 50.0']"
    assert_match "from 1 meal since 2026/09/01 · too few meals to tell · the only Wet food listed", response.body
    assert_match "from 7 meals since 2026/09/01 · the only Kibble food listed", response.body
    # Its best days open the meals, and a link opens all its meals.
    kibble_days = @pet.trackers.where(brand: "Royal Canin").order(:favorite_score).last(5)
    kibble_days.each { |meal| assert_select "#favorite_kibble a[href='#{pet_tracker_path(@pet, meal)}']" }
    assert_equal pet_trackers_path(@pet, brand: "royal canin", description: "indoor 27"), link_href("#favorite_kibble", "See its meals ›")
    assert_match "The score is the average of all meals of this food", response.body
  end

  test "the podium: medals for the top 3, numbers after, three more rows, then See all" do
    @pet.trackers.destroy_all
    10.times { |n| feed(date: "2026-09-01", food_type: "Wet", brand: "Brand#{n}", description: "Food", left_amount: n * 4) }

    get favorite_food_pet_trackers_url(@pet)
    assert_equal %w[🥇 🥈 🥉 4 5 6 7 8], css_select("#favorite_wet [aria-label^='#']").map { |mark| mark.text.strip }
    assert_equal %w[brand0 brand1 brand2 brand3 brand4 brand5 brand6 brand7], css_select("#favorite_wet summary .font-semibold.capitalize").map { |name| name.text.strip }
    assert_equal favorite_food_pet_trackers_path(@pet, food_type: "wet"), link_href("#favorite_wet", "See all 10 Wet foods ›")

    get favorite_food_pet_trackers_url(@pet, food_type: "wet", per_page: 5, page: 2)
    assert_equal %w[6 7 8 9 10], css_select("[aria-label^='#']").map { |mark| mark.text.strip }
    assert_select ".digg_pagination"
  end

  test "a food type chip and the search narrow the list" do
    get favorite_food_pet_trackers_url(@pet, food_type: "Kibble")
    assert_select "details summary", count: 1, text: /royal canin/i
    assert_select "a.bg-slate-900", "Kibble"

    get favorite_food_pet_trackers_url(@pet, q: "TUNA")
    assert_select "details summary", count: 1, text: /ciao/i

    get favorite_food_pet_trackers_url(@pet, q: "nothing like this")
    assert_select "#favorite_foods", text: /No foods match your search\./
  end

  private

  def link_href(scope, text)
    css_select("#{scope} a").find { |link| link.text.strip == text }&.[]("href")
  end

  def feed(hungry: "💖 Yes, eat right away", love: "💕", **attrs)
    @pet.trackers.create!(hungry: hungry, love: love, amount: 50, left_amount: 0, **attrs)
  end
end
