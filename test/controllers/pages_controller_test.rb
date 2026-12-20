require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  # Google requires the privacy policy and terms to be reachable without signing in,
  # and the app offers them in every language.
  test "the public pages are reachable without signing in, in every language" do
    I18n.available_locales.each do |locale|
      I18n.with_locale(locale) do
        { about: about_url(locale: locale), doc: doc_url(locale: locale), doc_topic: doc_topic_url(topic: "today", locale: locale),
          privacy: privacy_url(locale: locale), terms: terms_url(locale: locale) }.each do |name, url|
          get url
          assert_response :success, "#{name} (#{locale}) was #{response.status}"
        end
      end
    end
  end

  test "the guide's hub lists every topic in its group, each linked to its page and from the Docs menu, in every language" do
    I18n.available_locales.each do |locale|
      get doc_url(locale: locale)
      I18n.with_locale(locale) do
        Guide::GROUPS.each do |group, ids|
          assert_select "#guide_#{group} h2", text: I18n.t("doc_page.ui.groups.#{group}")
          assert_equal ids, css_select("#guide_#{group} li[data-topic]").map { |row| row["data-topic"] }
        end
        Guide.topics.each do |topic|
          assert_select "#guide li[data-topic=#{topic.id}] a[href=?]", doc_topic_path(topic: topic.id, locale: locale), text: /#{Regexp.escape(topic.title)}/
          assert_select "#btn-doc a[href=?]", doc_topic_path(topic: topic.id, locale: locale), text: /#{Regexp.escape(topic.title)}/
        end
      end
      assert_select "#guide li[data-topic]", Guide::IDS.size
      assert_select "input#guide_search[data-guide-target=query]"
    end
  end

  test "every topic has its own page with numbered steps and Previous / Next in the hub's order, in every language" do
    I18n.available_locales.each do |locale|
      I18n.with_locale(locale) do
        Guide.topics.each_with_index do |topic, i|
          get doc_topic_url(topic: topic.id, locale: locale)
          assert_response :success
          assert_select "h1", text: topic.title
          assert_select "#guide_topic main section li", minimum: 1
          assert_select "aside a[aria-current=page][href=?]", doc_topic_path(topic: topic.id, locale: locale)
          next_id = Guide::IDS[i + 1]
          previous_id = i.positive? ? Guide::IDS[i - 1] : nil
          assert_select "a[rel=prev][href=?]", doc_topic_path(topic: previous_id, locale: locale) if previous_id
          assert_select "a[rel=prev]", count: 0 unless previous_id
          assert_select "a[rel=next][href=?]", doc_topic_path(topic: next_id, locale: locale) if next_id
          assert_select "a[rel=next]", count: 0 unless next_id
        end
      end
    end
  end

  test "a step's lead is bold, the CSV topic has the file format, and pictures are folded" do
    get doc_topic_url(topic: "user_account", locale: :en)
    assert_select "main section ol li b", text: "Sign Up"
    assert_select "main details summary", text: /See the picture/
    assert_select "main details img[src*=user_account]"

    get doc_topic_url(topic: "import", locale: :en)
    assert_select "#import_format code", text: "hungry"
    assert_select "#import_format code", text: "💖 Yes, eat right away"
  end

  test "an unknown topic is not found" do
    get doc_topic_url(topic: "nothing_here", locale: :en)
    assert_response :not_found
  end

  test "the privacy page names the data the app holds and how Gmail access is used" do
    get privacy_url(locale: I18n.default_locale)
    body = response.parsed_body.text
    assert_includes body, I18n.t("privacy_page.title")
    assert_match(/gmail/i, body)
    assert_match(/ajicaretracker@gmail\.com/, body)
  end

  test "the terms page says the app is not veterinary advice" do
    get terms_url(locale: I18n.default_locale)
    assert_match(/veterinar/i, response.parsed_body.text)
  end

  test "both pages are linked from the footer" do
    get about_url(locale: I18n.default_locale)
    assert_select "footer a[href=?]", privacy_path(locale: I18n.default_locale)
    assert_select "footer a[href=?]", terms_path(locale: I18n.default_locale)
  end
end
