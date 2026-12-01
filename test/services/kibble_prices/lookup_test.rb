require "test_helper"
require "minitest/mock"

class KibblePrices::LookupTest < ActiveSupport::TestCase
  setup do
    @pet = pets(:one)
    @pet.trackers.destroy_all
    @pet.trackers.create!(date: Date.current, food_type: "Kibble", brand: "曙光", description: "無穀滋養鴨肉食譜",
                          hungry: "💖 Yes, eat right away", love: "💕", amount: 30, left_amount: 0, favorite_score: 45)
    @searched = []
  end

  def listing(title, price, store: "momo購物網", variant: nil, url: "https://www.momoshop.com.tw/product/#{title.hash.abs}")
    KibblePrices::Listing.new(source: "BigGo", store: store, title: title, variant: variant, price_twd: price, url: url)
  end

  # BigGo answers from listings_by_query; PChome finds nothing.
  def lookup(listings_by_query)
    big_go = ->(query) { @searched << query; listings_by_query.fetch(query, []) }
    KibblePrices::BigGoSearch.stub(:call, big_go) do
      KibblePrices::PchomeSearch.stub(:call, []) { KibblePrices::Lookup.new(@pet).call }
    end
  end

  test "ranks matching listings by price per kg, cheapest first" do
    result = lookup("曙光 無穀滋養鴨肉食譜" => [
      listing("Spring Natural 曙光 無穀滋養鴨肉 全齡貓 3磅", 690, store: "PChome 24h購物"),
      listing("曙光貓無穀 滋養鴨肉食譜300克", 199, store: "Yahoo拍賣"),
      listing("曙光貓無穀 滋養鴨肉食譜 12磅", 2800, store: "蝦皮商城"),
      listing("Spring Natural 曙光 無穀滋養雞肉 全齡貓 3磅", 500)       # chicken, not duck
    ]).sole

    assert_equal [ 507.0, 514.4, 663.3 ], result[:prices].map { |row| row[:price_per_kg] }
    cheapest = result[:prices].first
    assert_equal [ "3磅", 1.361, 690 ], cheapest.values_at(:bag_size_label, :bag_size_kg, :price_twd)
    assert_equal({ protein: 1 }, result[:rejected])
    assert_equal [ "曙光 無穀滋養鴨肉食譜" ], result[:queries], "no brand-wide search once the exact name finds prices"
  end

  test "searches the brand when the exact name finds nothing" do
    result = lookup("曙光 貓飼料" => [ listing("曙光貓無穀 滋養鴨肉食譜300克", 199) ]).sole

    assert_equal [ "曙光 無穀滋養鴨肉食譜", "曙光 貓飼料" ], result[:queries]
    assert_equal 1, result[:prices].size
  end

  test "keeps the cheapest listing per shop and size, and drops listings it cannot price" do
    result = lookup("曙光 無穀滋養鴨肉食譜" => [
      listing("曙光貓無穀 滋養鴨肉食譜300克", 199, store: "Yahoo拍賣"),
      listing("曙光貓無穀 滋養鴨肉食譜300克 新包裝", 189, store: "Yahoo拍賣"),
      listing("曙光貓無穀 滋養鴨肉食譜 3磅/12磅", 690),                  # two sizes, one price
      listing("曙光貓無穀 滋養鴨肉食譜 10g", 30)                         # under NT$50: not a bag of kibble
    ]).sole

    assert_equal [ 189 ], result[:prices].map { |row| row[:price_twd] }
    assert_equal({ bag_size: 1, price: 1 }, result[:rejected])
  end

  test "lists at most eight prices" do
    listings = (1..10).map { |n| listing("曙光貓無穀 滋養鴨肉食譜 #{n}kg", 700 * n, store: "shop #{n}") }

    assert_equal 8, lookup("曙光 無穀滋養鴨肉食譜" => listings).sole[:prices].size
  end

  # The listings a cat owner found on her price page, whose kibble name says
  # neither cat nor dog.
  CAT_AND_DOG_LISTINGS = [
    [ "Spring Natural 曙光 美國 s 天然無穀滋養鴨肉犬食譜_20磅(犬糧)", 3224 ],
    [ "Spring Natural 曙光 天然無穀滋養系列貓糧(雞肉/鴨肉/白鮭魚/火雞肉)12LB", 2415 ],
    [ "Spring Natural 曙光 天然無穀滋養系列犬糧(雞肉/鴨肉/鮭魚/火雞肉)4LB", 840 ],
    [ "Spring Natural 曙光 【s 】無穀滋養鴨肉 全齡貓 天然寵物食譜 貓飼料 貓糧_3磅(貓糧)", 690 ],
    [ "☆汪喵小舖2店☆ 美國 Spring Natural 曙光犬無穀 滋養鴨肉食譜300克 // 狗飼料 低升糖、低碳水化合物、高吸收消化", 250 ]
  ].freeze

  test "a cat's prices leave out dog food, even when the kibble name says neither" do
    listings = CAT_AND_DOG_LISTINGS.map { |title, price| listing(title, price, store: title[0, 12]) }
    result = lookup("曙光 無穀滋養鴨肉食譜" => listings).sole

    assert_equal [ 2415, 690 ], result[:prices].map { |row| row[:price_twd] }
    assert_equal 3, result[:rejected][:species]
  end

  test "a dog's prices leave out cat food and its brand search is for dog food" do
    @pet.update!(species: "dog")
    listings = CAT_AND_DOG_LISTINGS.map { |title, price| listing(title, price, store: title[0, 12]) }

    result = lookup("曙光 無穀滋養鴨肉食譜" => listings).sole
    assert_equal [ 3224, 840, 250 ], result[:prices].map { |row| row[:price_twd] }.sort.reverse

    assert_equal [ "曙光 無穀滋養鴨肉食譜", "曙光 狗飼料" ], lookup({}).sole[:queries]
  end

  test "a kibble neither source lists has no prices, after both searches" do
    result = lookup({}).sole

    assert_empty result[:prices]
    assert_equal [ "曙光 無穀滋養鴨肉食譜", "曙光 貓飼料" ], result[:queries]
    assert_equal [ "曙光 無穀滋養鴨肉食譜", "曙光 貓飼料" ], @searched
  end
end
