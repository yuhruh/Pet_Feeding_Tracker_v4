require "test_helper"

# The About page: Aji's profile, the story as a timeline, Pet Buddy, and a last
# card that asks visitors to sign up and sends signed-in readers to Today.
class AboutPageTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  test "visitors see Aji's profile, the story in three steps and the sign-up card" do
    get about_url(**L)

    assert_response :success
    assert_select "title", text: "The Story Behind Aji Tracker"
    assert_select "#about_profile h1", text: "Aji"
    assert_select "#about_profile img[src*='aji_face'][alt]"
    assert_select "#about_profile li", 4
    assert_select "#about_profile li", text: /Loves chicken/
    assert_select "#about_story > li", 3
    assert_select "#about_story h3", text: "A spreadsheet"
    assert_select "#about_learn_more[href='https://www.petbuddytraining.com/'][target=_blank][rel=noopener]"
    assert_select "#about_next a[href='#{new_registrations_path(**L)}']", text: "Get Started"
    assert_select "#about_next a[href='#{today_path(**L)}']", count: 0
  end

  test "signed in, the last card goes to Today, and the menus link back to About" do
    log_in_as(users(:one))
    get about_url(**L)

    assert_select "#about_next a[href='#{today_path(**L)}']", text: "Go to Today"
    assert_select "#about_next a[href='#{new_registrations_path(**L)}']", count: 0
    assert_select "#nav-account a[href='#{about_path(**L)}']", text: /About Aji Tracker/
    assert_select "#sheet-more a[href='#{about_path(**L)}']", text: /About Aji Tracker/
  end

  test "the page reads in every language" do
    I18n.available_locales.each do |locale|
      get about_url(locale: locale)
      assert_select "#about_profile h1", text: I18n.t("about_page.name", locale: locale)
      assert_select "#about_story h3", text: I18n.t("about_page.step_app", locale: locale)
    end
  end

  test "the published photos carry no camera or location data" do
    %w[aji_cover.jpg aji_face.jpg].each do |name|
      bytes = Rails.root.join("app/assets/images", name).binread
      assert_not_includes bytes, "Exif", "#{name} still has EXIF data"
    end
  end
end
