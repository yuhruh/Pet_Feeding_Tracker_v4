require "application_system_test_case"

# The guide's hub: search filters the topics as you type, and old /doc#topic links
# reach the topic's own page.
class GuideTest < ApplicationSystemTestCase
  test "search filters the topics by their steps, hides empty groups, and says when nothing matches" do
    visit doc_url(locale: :en)
    assert_selector "#guide li[data-topic]", count: Guide::IDS.size

    fill_in "guide_search", with: "litter"
    assert_selector "#guide li[data-topic=today]"
    assert_selector "#guide li[data-topic=households]"
    assert_no_selector "#guide li[data-topic=dry_food]"
    assert_no_selector "#guide_get_started"

    fill_in "guide_search", with: "zebra crossing"
    assert_text 'No topic matches "zebra crossing".'
    assert_no_selector "#guide li[data-topic]"

    fill_in "guide_search", with: ""
    assert_selector "#guide li[data-topic]", count: Guide::IDS.size
    assert_no_text "No topic matches"
  end

  test "a topic page's search box opens the hub, filtered" do
    page.driver.browser.manage.window.resize_to(1280, 900)
    visit doc_topic_url(topic: "today", locale: :en)
    fill_in "guide_search", with: "kibble\n"
    assert_current_path(/\/en\/doc\?q=kibble/)
    assert_selector "#guide li[data-topic=kibble_prices]"
    assert_no_selector "#guide li[data-topic=medications]"
  ensure
    page.driver.browser.manage.window.resize_to(1400, 1400)
  end

  test "an old /doc#topic link goes to the topic's page" do
    visit "#{doc_url(locale: :en)}#kibble_prices"
    assert_current_path doc_topic_path(topic: "kibble_prices", locale: :en)
    assert_selector "h1", text: "Kibble Prices"
  end
end
