require "test_helper"

class PageVisitTest < ActiveSupport::TestCase
  CHROME = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/161.0.0.0 Safari/537.36".freeze

  setup do
    @cache, Rails.cache = Rails.cache, ActiveSupport::Cache::MemoryStore.new
  end
  teardown { Rails.cache = @cache }

  def record(**options)
    PageVisit.record(page: "home", ip: "203.0.113.7", user_agent: CHROME, own_host: "app.example", **options)
  end

  test "one row per visitor, day and page, without the IP address" do
    2.times { record(time_zone: "Asia/Taipei") }
    visit = PageVisit.sole
    assert_equal [ "home", "TW", nil ], [ visit.page, visit.country_code, visit.source ]
    assert_no_match "203.0.113.7", visit.attributes.to_s

    record(page: "sign_up")
    record(ip: "203.0.113.8")
    assert_equal 3, PageVisit.count
    assert_equal 2, PageVisit.distinct.count(:visitor_hash)
  end

  test "the same visitor can't be matched to the next day" do
    record
    travel 1.day
    record
    assert_equal 2, PageVisit.distinct.count(:visitor_hash)
  end

  test "bots and unknown pages aren't counted" do
    record(user_agent: "Mozilla/5.0 (compatible; Googlebot/2.1)")
    record(user_agent: nil)
    record(page: "secret")
    assert_equal 0, PageVisit.count
  end

  test "where a visitor came from" do
    { [ "LinkedIn", "" ] => "linkedin", [ nil, "www.linkedin.com" ] => "linkedin", [ nil, "lnkd.in" ] => "linkedin", [ nil, "www.google.com.tw" ] => "google",
      [ nil, "x.com" ] => "x", [ nil, "t.co" ] => "x", [ nil, "blog.example.org" ] => "blog.example.org", [ nil, "www.app.example" ] => nil,
      [ nil, "" ] => nil, [ nil, "<script>" ] => nil, [ { "a" => "b" }, nil ] => "ab" }.each do |(utm, referrer), source|
      source.nil? ? assert_nil(PageVisit.source_of(utm, referrer, "app.example"), referrer) : assert_equal(source, PageVisit.source_of(utm, referrer, "app.example"))
    end
  end

  test "a time zone's country, in each language" do
    assert_equal %w[TW TW JP IN], [ "Asia/Taipei", "Taipei", "Asia/Tokyo", "Asia/Calcutta" ].map { Country.for_time_zone(it).code }
    [ "UTC", "Nowhere/Else", "", nil ].each { assert_nil Country.for_time_zone(it) }
    assert_equal %w[Japan 日本 日本], %i[en zh-TW ja].map { |locale| I18n.with_locale(locale) { Country.new("JP").name } }
    assert_equal "🇹🇼", Country.new("TW").flag
  end
end
