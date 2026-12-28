require "test_helper"

# What the pages call someone's pets: "cats" when they only have cats, "dogs" when
# they only have dogs, and "pets" when they have both or none yet (Pet.kind_of).
class PetWordsTest < ActionDispatch::IntegrationTest
  L = { locale: :en }.freeze

  setup do
    @owner = users(:one)
    @household = households(:one)
    @cat = pets(:one) # household one's only pet, a cat
    log_in_as @owner
  end

  test "cats only, dogs only, both, or none" do
    assert_equal "cat", Pet.kind_of(@household.pets)
    @cat.update!(species: "dog")
    assert_equal "dog", Pet.kind_of(@household.pets)
    @household.pets.create!(petname: "Mochi", weight: 4, gender: "♀️ Female", species: "cat")
    assert_equal "pet", Pet.kind_of(@household.pets)
    assert_equal "pet", Pet.kind_of(Pet.none)
    assert_equal({ pet: "dog", pets: "dogs", Pet: "Dog" }, Pet.words("dog"))
  end

  test "a household with only dogs is named and described with dogs" do
    @cat.update!(species: "dog")
    get household_url(**L)
    assert_select "#household_name", text: "Userone's dogs"
    assert_select "#household_intro", text: "The people who help look after your dogs."

    get today_url(**L)
    assert_select "section h2", text: "My dogs"
    get users_url(**L)
    assert_select "span", text: "Dogs"
  end

  test "a household with cats and dogs is named and described with pets" do
    @household.pets.create!(petname: "Rex", weight: 24, gender: "♂️ Male", species: "dog")
    get household_url(**L)
    assert_select "#household_name", text: "Userone's pets"
    get today_url(**L)
    assert_select "section h2", text: "My pets"
  end

  test "in other languages too" do
    @cat.update!(species: "dog")
    get household_url(locale: "zh-TW")
    assert_select "#household_name", text: "Userone 的狗狗"
    get household_url(locale: "ja")
    assert_select "#household_name", text: "Useroneの犬たち"
  end

  test "the litter details ask which dog, and the invitation email is about dogs" do
    @cat.update!(species: "dog")
    box = @household.care_spots.create!(kind: :litter_box)
    event = @household.care_events.create!(kind: :litter, care_spot: box, actions: [ "scooped" ], actor: @owner, occurred_at: Time.current)
    get edit_care_event_url(event, **L)
    assert_select "legend", text: "Which dog (if known)"

    invitation = @household.invitations.create!(email: "mom@example.com", invited_by: @owner)
    mail = HouseholdMailer.with(invitation: invitation, token: invitation.token, locale: "en").invitation
    assert_equal "You're invited to help look after dogs on Pet Tracker", mail.subject
  end
end
