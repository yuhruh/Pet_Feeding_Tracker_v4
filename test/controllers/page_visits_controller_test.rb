require "test_helper"

class PageVisitsControllerTest < ActionDispatch::IntegrationTest
  AGENT = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/161.0.0.0 Safari/537.36".freeze

  def report(agent: AGENT, **params)
    post page_visits_path, params: { page: "home", time_zone: "Asia/Tokyo", referrer: "www.google.com" }.merge(params), headers: { "User-Agent" => agent }
    assert_response :no_content
  end

  test "a visitor's page is counted" do
    assert_difference("PageVisit.count", 1) { report }
    assert_equal [ "home", "google", "JP" ], PageVisit.last.values_at(:page, :source, :country_code)
  end

  test "someone signed in, the app, a bot and an unknown page aren't" do
    assert_no_difference("PageVisit.count") do
      report(agent: "#{AGENT} Hotwire Native Android")
      report(agent: "Googlebot")
      report(page: "nope")
      log_in_as(users(:one))
      report
    end
  end

  test "public pages report their visit; signed-in and private pages don't" do
    { home_path => "home", about_path => "about", doc_path => "guide", privacy_path => "privacy", terms_path => "terms",
      new_session_path => "sign_in", new_registrations_path => "sign_up" }.each do |path, page|
      get path
      assert_select "[data-controller=visit][data-visit-page-value=#{page}]", 1, path
    end
    get shared_pet_trackers_path(share_token: pets(:one).share_token)
    assert_select "[data-controller=visit]", 0

    log_in_as(users(:one))
    get about_path
    assert_select "[data-controller=visit]", 0
  end

  test "the Privacy page says visits are counted" do
    { en: "Visits to the public pages", "zh-TW": "公開頁面的造訪", ja: "公開ページへの訪問" }.each do |locale, words|
      get privacy_path(locale: locale)
      assert_includes response.body, words
    end
  end
end
