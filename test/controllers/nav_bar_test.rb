require "test_helper"

# The top bar on wide screens: five sections and an account menu. One cat's
# section links straight to its page; several cats get a menu that asks which.
class NavBarTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @aji = pets(:one)
  end

  test "with one cat, each section links to that cat's page and the current one is marked" do
    log_in_as(@owner)
    get pet_health_checks_url(@aji, **L)

    assert_select "#nav-bar a[href='#{pet_trackers_path(@aji, **L)}']", text: "Trackers"
    assert_select "#nav-bar a[href='#{dry_foods_path(**L)}']", text: "Dry food"
    assert_select "#nav-bar a[href='#{pet_health_checks_path(@aji, **L)}'][aria-current=page]", text: "Health"
    assert_select "#nav-bar a[href='#{pet_vet_visits_path(@aji, **L)}']", text: "Vet visits"
    assert_select "#nav-bar [aria-current=page]", count: 1
    assert_select ".btn[data-target^='nav-']", count: 1 # only the account menu
  end

  test "with two cats, a section asks which cat, with a ＋ for adding" do
    momo = households(:one).pets.create!(petname: "momo")
    log_in_as(@owner)
    get today_url(**L)

    assert_select ".btn[data-target='nav-health']", text: /Health/
    assert_select "#nav-health a[href='#{pet_health_checks_path(momo, **L)}']", text: /Momo/
    assert_select "#nav-health a[href='#{new_pet_health_check_path(momo, **L)}'][aria-label=?]", "Add a health check for Momo"
    assert_select "#nav-trackers a[href='#{new_pet_tracker_path(@aji, **L)}'] img[src*=plus_icon]"
    assert_select "#nav-vet-visits a[href='#{new_pet_vet_visit_path(momo, **L)}']", count: 0
  end

  test "the account menu has the account, cats, guide, languages and sign out" do
    log_in_as(@owner)
    get today_url(**L)

    assert_select ".btn[data-target='nav-account'][aria-label='Account menu']"
    assert_select "#nav-account" do
      assert_select "p", text: @owner.email_address
      assert_select "a[href='#{users_path(**L)}']", text: /My account/
      assert_select "a[href='#{pets_path(**L)}']", text: /My cats/
      assert_select "a[href='#{doc_path(**L)}']", text: /Guide/
      assert_select "a[aria-current=true]", text: /English/
      assert_select "a", text: /日本語/
      assert_select "form[action='#{session_path(**L)}'] button", text: "Sign out"
    end
  end

  test "a cat shared through a vet visit shows in Vet visits, marked shared" do
    stranger = users(:two)
    their_cat = pets(:two)
    appointment = their_cat.vet_visits.create!(visit_date: Date.current, question: "Why?")
    appointment.vet_visit_members.create!(user: @owner)
    log_in_as(@owner)
    get today_url(**L)

    assert_not_equal stranger.owned_household, @owner.owned_household
    assert_select "#nav-vet-visits a[href='#{pet_vet_visits_path(their_cat, **L)}']", text: /shared/
    assert_select "#nav-health a[href='#{pet_health_checks_path(their_cat, **L)}']", count: 0
  end

  test "the trackers page links to the favorite foods, which left the bar" do
    log_in_as(@owner)
    get pet_trackers_url(@aji, **L)

    assert_select "a#favorite_foods_link[href='#{favorite_food_pet_trackers_path(@aji, **L)}']", text: /Favorites/ do |link|
      assert_select link, "img[src*='favorites_icon'][aria-hidden=true]"
      assert_select link, "svg[aria-hidden=true]" # the sparkle lines
      assert_no_match(/🏆/, link.text)
    end
    assert_select "#nav-bar a[href='#{pet_trackers_path(@aji, **L)}'][aria-current=page]", text: "Trackers"
    assert_select "#cat_switcher", count: 0 # one cat
  end

  test "on a phone, the tab bar has Today, Trackers, Food, Health and More; More holds vet visits and the account" do
    log_in_as(@owner)
    get pet_vet_visits_url(@aji, **L)

    assert_select "#tab-bar" do
      assert_select "a[href='#{today_path(**L)}']", text: /Today/
      assert_select "a[href='#{pet_trackers_path(@aji, **L)}']", text: /Trackers/
      assert_select "a[href='#{dry_foods_path(**L)}']", text: /Food/
      assert_select "a[href='#{pet_health_checks_path(@aji, **L)}']", text: /Health/
      assert_select ".btn[data-target='sheet-more']", text: /More/
      assert_select "[aria-current=page]", count: 0 # Vet visits is under More
    end
    assert_select "#sheet-more" do
      assert_select "a[href='#{pet_vet_visits_path(@aji, **L)}']", text: /Vet visits/
      assert_select "a[href='#{users_path(**L)}']", text: /#{@owner.username}/
      assert_select "a[href='#{pets_path(**L)}']", text: /My cats/
      assert_select "a[href='#{doc_path(**L)}']", text: /Guide/
      assert_select "form[action='#{session_path(**L)}'] button", text: /Sign out/
    end
  end

  test "on a phone with two cats, Trackers and Health ask which cat, and the trackers page switches cats" do
    momo = households(:one).pets.create!(petname: "momo")
    log_in_as(@owner)
    get pet_trackers_url(@aji, **L)

    assert_select "#tab-bar .btn[data-target='sheet-trackers'][aria-current=page]"
    assert_select "#tab-bar .btn[data-target='sheet-health']"
    assert_select "#sheet-health a[href='#{pet_health_checks_path(momo, **L)}']", text: /Momo/
    assert_select "#sheet-health a[href='#{new_pet_health_check_path(momo, **L)}']"
    assert_select "#sheet-more .btn[data-target='sheet-vet-visits']", text: /Mystring · Momo/
    assert_select "#sheet-vet-visits a[href='#{pet_vet_visits_path(momo, **L)}']"
    assert_select "#cat_switcher a[aria-current=page][href='#{pet_trackers_path(@aji, **L)}']", text: /Mystring/
    assert_select "#cat_switcher a[href='#{pet_trackers_path(momo, **L)}']", text: /Momo/
  end

  test "visitors get Features, About, Guide, a language menu and sign in" do
    get about_url(**L)

    assert_select "nav a[href='#{about_path(**L)}']", text: "About"
    assert_select "nav a[href='#{doc_path(**L)}']", text: "Guide"
    assert_select "#nav-language a", I18n.available_locales.size
    assert_select "nav a[href='#{new_session_path(**L)}']", text: "Sign In"
    assert_select "#nav-account", count: 0
    assert_select "#tab-bar", count: 0
    assert_select "#sheet-visitor a[href='#{new_registrations_path(**L)}']", text: "Get Started"
  end
end
