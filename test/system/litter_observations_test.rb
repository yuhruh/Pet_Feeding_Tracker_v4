require "application_system_test_case"

# A caregiver scoops, then adds what they saw and which cat; the timeline shows
# it (diarrhea and blood in red), the owner finds it in the cat's history, and the
# viewer link shows it without the note.
class LitterObservationsTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @household = households(:one)
    @pet = pets(:one)
    @pet.update!(petname: "Aji")
    @mom = User.create!(username: "mom", email_address: "mom@example.com", email_address_confirmation: "mom@example.com",
                        password: "password123", timezone: "Asia/Taipei")
    @household.memberships.create!(user: @mom, role: :caregiver)
    @box = @household.care_spots.create!(kind: :litter_box, name: "Upstairs box")
  end

  def sign_in(user, lands_on:)
    visit new_session_url(locale: LOCALE)
    find("#email_address").set(user.email_address)
    find("#password").set("password123")
    click_on "Sign in"
    assert_selector "h1", text: lands_on, wait: 10 # the first page after sign-in can be slow when the whole suite runs
  end

  # The tiles' text is shown with a capital letter.
  def tap(answer, in_question:)
    find("fieldset", text: /\A#{Regexp.escape(in_question)}/i).find("label", text: /\A#{Regexp.escape(answer)}\z/i).click
  end

  test "tapping an answer again clears it, and 4+ asks for the number" do
    scooped = CareEvent.create!(kind: :litter, care_spot: @box, actions: [ "scooped" ], actor: @mom, occurred_at: 20.minutes.ago, details: { pee: "few", stool: "soft" })
    sign_in(@mom, lands_on: "Today")
    visit edit_care_event_url(scooped, locale: LOCALE)

    assert_no_selector "#details_poop_count"
    tap "few", in_question: "Pee clumps"
    tap "hard", in_question: "Stool"
    tap "4+", in_question: "Poops"
    fill_in "details_poop_count", with: "7"
    find("label", text: "Full change").click
    click_on "Save"
    assert_text "Saved."
    assert_equal({ "poop_count" => 7, "stool" => "hard" }, scooped.reload.details)
    assert_equal %w[scooped full_change], scooped.actions

    visit edit_care_event_url(scooped, locale: LOCALE)
    assert_field "details_poop_count", with: "7"
    tap "4+", in_question: "Poops"
    assert_no_selector "#details_poop_count"
    click_on "Save"
    assert_text "Saved."
    assert_equal({ "stool" => "hard" }, scooped.reload.details)
  end

  test "a caregiver adds litter observations, the owner and the viewer see them" do
    sign_in(@mom, lands_on: "Today")
    find("##{ActionView::RecordIdentifier.dom_id(@box)}").click_on "Scooped"
    within("#care_notice") { click_on "Change" }
    within("#care_notice") { click_on "Add details" }

    within("#litter_observations") do
      tap "Aji", in_question: "Which cat (if known)"
      tap "normal", in_question: "Pee clumps"
      tap "2", in_question: "Poops"
      tap "diarrhea", in_question: "Stool"
      tap "blood", in_question: "Something unusual"
    end
    fill_in "Note", with: "a little blood"
    click_on "Save"

    assert_text "Saved."
    scooped = CareEvent.litter.sole
    assert_equal @pet, scooped.pet
    assert_equal({ "pee" => "normal", "poop_count" => 2, "stool" => "diarrhea", "unusual" => [ "blood" ] }, scooped.details)
    within("##{ActionView::RecordIdentifier.dom_id(scooped)}") do
      assert_text "Upstairs box: scooped · Mom · Aji · pee normal · 2 poops · stool diarrhea · blood"
      assert_selector ".text-red-600", text: "stool diarrhea · blood"
    end

    find(".btn[data-target='nav-account']").click
    within("#nav-account") { click_on "Sign out" }
    sign_in(@owner, lands_on: /my cats/i)
    visit pet_trackers_url(pet_id: @pet, locale: LOCALE)
    within("#litter_observations") do
      assert_text "Upstairs box: scooped · Mom · pee normal · 2 poops · stool diarrhea · blood"
      assert_text "a little blood"
    end

    link = @household.viewer_links.create!(name: "Grandma", created_by: @owner)
    visit viewer_page_url(token: link.token, locale: LOCALE)
    assert_text "Aji · pee normal · 2 poops · stool diarrhea · blood"
    assert_no_text "a little blood"
  end
end
