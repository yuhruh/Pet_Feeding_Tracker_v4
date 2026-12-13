require "test_helper"

class PetTest < ActiveSupport::TestCase
  setup do
    @pet = pets(:one)
    @pet.trackers.destroy_all
    @bag = dry_foods(:one)
  end

  test "favorite_kibbles lists only kibble, most loved first" do
    feed(food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27", love: "🔺")
    feed(food_type: "Kibble", brand: "Orijen", description: "Six Fish")
    refuse(food_type: "Kibble", brand: "Plain", description: "Kibble")
    feed(food_type: "Wet", brand: "Ciao", description: "Tuna")
    feed(food_type: "Freeze-Dried", brand: "Absolute", description: "Chicken")

    assert_equal [ "orijen", "royal canin" ], @pet.favorite_kibbles.map { |f| f[:brand] }
  end

  test "favorite_kibbles leaves out ordinary kibbles, old feedings and anything past the limit" do
    3.times { refuse(food_type: "Kibble", brand: "Low", description: "Score") }
    feed(food_type: "Kibble", brand: "Old", description: "Feeding", date: 5.months.ago.to_date)
    feed(food_type: "Kibble", brand: "Recent", description: "Feeding", date: (3.months.ago - 2.weeks).to_date)
    # Meal scores 33, 34, 36, 37, 39, 40: a tenth more of the bowl eaten each time.
    (1..6).each { |n| feed(food_type: "Kibble", brand: "Brand #{n}", description: "Kibble", amount: 10, left_amount: 6 - n) }

    assert_equal (2..6).map { |n| "brand #{n}" }.reverse, @pet.favorite_kibbles.map { |f| f[:brand] }
    assert_includes @pet.favorite_kibbles(limit: 10).map { |f| f[:brand] }, "recent", "fed three and a half months ago is within the four-month window"
    assert_not_includes @pet.favorite_kibbles(limit: 10).map { |f| f[:brand] }, "low"
    assert_includes @pet.favorite_kibbles(since: 6.months.ago, limit: 10).map { |f| f[:brand] }, "old"
    assert_equal [ "brand 6" ], @pet.favorite_kibbles(margin: 3).map { |f| f[:brand] }
    assert_equal 2, @pet.favorite_kibbles(limit: 2).size
  end

  test "favorite_kibbles links the bag the kibble was last fed from" do
    feed(food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27", date: 2.days.ago.to_date, dry_food: @bag)
    feed(food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27", date: 1.day.ago.to_date)
    feed(food_type: "Kibble", brand: "Orijen", description: "Six Fish")
    refuse(food_type: "Kibble", brand: "Plain", description: "Kibble")

    kibbles = @pet.favorite_kibbles.index_by { |f| f[:brand] }
    assert_equal @bag, kibbles["royal canin"][:dry_food]
    assert_nil kibbles["orijen"][:dry_food]
  end

  test "the only kibble fed lately is a favorite" do
    feed(food_type: "Kibble", brand: "Royal Canin", description: "Indoor 27", love: "🔺")

    assert_equal [ "royal canin" ], @pet.favorite_kibbles.map { |f| f[:brand] }
  end

  test "a food fed once stays near the usual; a food loved many times ranks first" do
    feed(food_type: "Wet", brand: "Once", description: "Great day", come_back_to_eat: "1:00, 2:00, 3:00, 4:00, 5:00")
    10.times { |n| feed(food_type: "Wet", brand: "Steady", description: "Loved", date: n.days.ago.to_date) }
    10.times { |n| feed(food_type: "Wet", brand: "Meh", description: "So so", love: "🔺", hungry: "🔺 No, not really. Ate A Little", date: n.days.ago.to_date) }

    foods = @pet.favorite_foods.index_by { |f| f[:brand] }
    assert_equal [ "steady", "once", "meh" ], @pet.favorite_foods.map { |f| f[:brand] }
    assert_equal 50, foods["once"][:results].first[:favorite_score], "its one meal scored 50"
    assert_operator foods["once"][:score], :<, 40
    assert_equal 10, foods["steady"][:count]
  end

  test "newer meals count more than older ones" do
    5.times { feed(food_type: "Wet", brand: "Used to love", description: "Tuna", date: 1.year.ago.to_date) }
    5.times { refuse(food_type: "Wet", brand: "Used to love", description: "Tuna") }
    5.times { refuse(food_type: "Wet", brand: "Loves now", description: "Chicken", date: 1.year.ago.to_date) }
    5.times { feed(food_type: "Wet", brand: "Loves now", description: "Chicken") }

    foods = @pet.favorite_foods
    assert_equal [ "loves now", "used to love" ], foods.map { |f| f[:brand] }
    assert foods.first[:favorite]
    assert_not foods.second[:favorite]
  end

  test "each food is compared with the usual score for its own type" do
    3.times { feed(food_type: "Wet", brand: "Ciao", description: "Tuna") }
    3.times { feed(food_type: "Wet", brand: "Inaba", description: "Chicken", love: "🔺") }
    3.times { feed(food_type: "Kibble", brand: "Orijen", description: "Six Fish", hungry: "🔺 No, not really. Ate A Little", amount: 10, left_amount: 4) }
    3.times { feed(food_type: "Kibble", brand: "Plain", description: "Kibble", hungry: "🔺 No, not really. Ate A Little", love: "🔺", amount: 10, left_amount: 8) }

    foods = @pet.favorite_foods.index_by { |f| f[:brand] }
    assert_operator foods["orijen"][:score], :<, foods["inaba"][:score], "kibble scores lower than wet food"
    assert foods["orijen"][:favorite], "but beats the usual kibble"
    assert_not foods["inaba"][:favorite]
    assert foods["ciao"][:favorite]
    assert_equal foods["orijen"][:usual], foods["plain"][:usual]
    assert_not_equal foods["orijen"][:usual], foods["ciao"][:usual]
  end

  test "meals at a cat hotel are left out of the favorites" do
    feed(food_type: "Wet", brand: "Ciao", description: "Tuna")
    feed(food_type: "Wet", brand: "Hotel", description: "Food", note: "Cat hotel stay")

    assert_equal [ "ciao" ], @pet.favorite_foods.map { |f| f[:brand] }
  end

  private

  # A loved meal, eaten up: it scores 40.
  def feed(date: Date.current, **attrs)
    @pet.trackers.create!({ date: date, hungry: "💖 Yes, eat right away", love: "💕", amount: 1, left_amount: 0 }.merge(attrs))
  end

  # A refused meal, left untouched: it scores 0.
  def refuse(**attrs)
    feed(hungry: "❌ No, not interested", love: "❌", left_amount: 1, **attrs)
  end
end
