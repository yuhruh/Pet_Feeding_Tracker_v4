require "test_helper"

class AppStatsTest < ActiveSupport::TestCase
  # Monday 28 Dec 2026, 15:00 in Taipei.
  NOW = Time.utc(2026, 12, 28, 7)

  setup do
    travel_to NOW
    [ Tracker, CareEvent, HealthCheck, VetVisit, DryFood ].each { |model| model.update_all(created_at: 3.years.ago) }
    User.update_all(created_at: Time.utc(2026, 10, 5))
    @owner, @other = users(:one), users(:two)
  end

  def care(household, actor, at, **attributes)
    box = household.care_spots.find_or_create_by!(kind: :litter_box)
    CareEvent.create!(kind: :litter, care_spot: box, actions: [ "scooped" ], actor: actor, occurred_at: Time.current).tap { it.update_columns(created_at: at, **attributes) }
  end

  test "bars: a day each, 7 days each up to today, or a month each" do
    days = AppStats.new("4w").buckets
    assert_equal [ 28, Date.new(2026, 12, 1), Date.new(2026, 12, 28) ], [ days.size, days.first.first, days.last.last ]

    weeks = AppStats.new("12w").buckets
    assert_equal 12, weeks.size
    assert_equal Date.new(2026, 12, 22)..Date.new(2026, 12, 28), weeks.last
    weeks.each_cons(2) { |a, b| assert_equal a.last + 1, b.first }

    assert_equal [ 7, 8, 9, 10, 11, 12 ].map { Date.new(2026, it, 1) }, AppStats.new("6m").buckets.map(&:first)
    assert_equal 12, AppStats.new("ytd").buckets.size
    assert_equal [ 10, 11, 12 ], AppStats.new("all").buckets.map { it.first.month }
    assert_equal "12w", AppStats.new("junk").period
  end

  test "active households and people come from saved records, each counted once" do
    trackers(:one).update_columns(created_at: 1.day.ago)
    care(households(:one), @other, 2.days.ago)
    care(households(:one), @other, 2.days.ago)
    tiles = AppStats.new.tiles
    assert_equal 1, tiles[:active_households].value
    assert_equal 2, tiles[:active_people].value # the owner's meal, the helper's care
    assert_equal 1, tiles[:meals].value
    assert_equal [ 0 ] * 11 + [ 1 ], AppStats.new.active_households
  end

  test "an undone care record doesn't count" do
    care(households(:one), @owner, 1.day.ago, undone_at: Time.current)
    assert_equal 0, AppStats.new.tiles[:active_households].value
  end

  test "the week before stops at the same time of day" do
    care(households(:one), @owner, 7.days.ago - 1.hour)
    care(households(:two), @other, 7.days.ago + 1.hour) # after 15:00 a week ago: in neither
    tile = AppStats.new.tiles[:active_households]
    assert_equal [ 0, 1, -1 ], [ tile.value, tile.previous, tile.change ]
  end

  test "the demo account and its household are left out" do
    @owner.update_columns(email_address: User::DEMO_EMAIL, created_at: Time.current)
    trackers(:one).update_columns(created_at: 1.hour.ago)
    care(households(:one), @owner, 1.hour.ago)
    stats = AppStats.new
    assert_equal [ 0, 0, 0, 0 ], stats.tiles.values.map(&:value)
    assert_equal [ User.count - 1, Household.count - 1 ], [ stats.total_people, stats.total_households ]
    assert stats.features.all? { |_, households, times| households.zero? && times.zero? }
  end

  test "a new account counts on its Taipei day" do
    @other.update_columns(created_at: Time.utc(2026, 12, 26, 17)) # 27 Dec, 01:00 in Taipei
    assert_equal 1, AppStats.new("4w").new_people[-2]
    assert_equal 1, AppStats.new.tiles[:new_people].value
  end

  test "features: households first, then times" do
    2.times { care(households(:one), @owner, 1.day.ago) }
    care(households(:two), @other, 1.day.ago)
    trackers(:one).update_columns(created_at: 1.day.ago)
    assert_equal [ [ :litter, 2, 3 ], [ :meals, 1, 1 ] ], AppStats.new.features.first(2)
    assert_equal AppStats::FEATURES.sort, AppStats.new.features.map(&:first).sort
  end

  test "visitors, where they came from, and the way to sign-up" do
    assert_nil AppStats.new.counting_since
    visit = ->(day, who, page, **more) { PageVisit.create!(visited_on: day, visitor_hash: who, page: page, **more) }
    visit.(Date.new(2026, 12, 27), "a", "home", source: "linkedin", country_code: "TW")
    visit.(Date.new(2026, 12, 27), "a", "sign_up")
    visit.(Date.new(2026, 12, 28), "b", "home", country_code: "JP")
    @other.update_columns(created_at: Time.current)
    stats = AppStats.new
    assert_equal 2, stats.visitors
    assert_equal 2, stats.visitors_by_bucket.last
    assert_equal({ visitors: 2, opened_sign_up: 1, new_people: 1 }, stats.funnel)
    assert_equal({ "linkedin" => 1, nil => 1 }, stats.sources.to_h)
    assert_equal [ [ "home", 2 ], [ "sign_up", 1 ] ], stats.pages
    assert_equal [ [ "TW", User.count, 1 ], [ "JP", 0, 1 ] ], stats.countries.map { |country, people, visitors| [ country.code, people, visitors ] }
  end
end
