require "test_helper"

class WeighRemindersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner, @pet = users(:one), pets(:one)
    @pet.trackers.update_all(weight: nil)
  end

  def save(pet = @pet, **params) = patch(pet_weigh_reminder_path(pet), params: params)

  test "the card starts at 2 weeks and follows what the owner picks" do
    log_in_as(@owner)
    get pet_path(@pet)
    assert_select "#weigh_every_two_weeks[checked]"
    assert_select "#weigh_reminder_enabled[checked]"

    save(every: "7")
    assert_redirected_to pet_path(@pet)
    assert_equal 7, @pet.reload.weigh_every_days
    follow_redirect!
    assert_select "#weigh_every_weekly[checked]"

    save(every: "custom", days: "20")
    assert_equal 20, @pet.reload.weigh_every_days
    get pet_path(@pet)
    assert_select "#weigh_every_custom[checked]"
    assert_select "#weigh_every_days[value='20']:not([disabled])"
  end

  test "off hides the choices and on brings the last one back" do
    log_in_as(@owner)
    save(every: "30")
    save(enabled: "0")
    assert_not @pet.reload.weigh_reminders?
    get pet_path(@pet)
    assert_select "#weigh_every_monthly", 0
    assert_select "[role=status]", text: I18n.t("pets.weigh_reminder.off")

    save(enabled: "1")
    get pet_path(@pet)
    assert_select "#weigh_every_monthly[checked]"
  end

  test "a number of days outside 1 to 365 isn't saved, and says why" do
    log_in_as(@owner)
    [ "0", "366", "", "2.5", "abc" ].each do |days|
      save(every: "custom", days: days)
      assert_response :unprocessable_entity, days.inspect
      assert_select "[role=alert]", text: I18n.t("pets.weigh_reminder.invalid")
      assert_equal 14, @pet.reload.weigh_every_days
    end
  end

  test "the card says when it was last weighed and the next reminder" do
    travel_to ActiveSupport::TimeZone["Asia/Taipei"].local(2026, 12, 28, 10) do
      log_in_as(@owner)
      CareEvent.create!(kind: :weight, pet: @pet, value: 4.1, actor: @owner, occurred_at: 2.days.ago)
      get pet_path(@pet)
      assert_select "p", text: "Last weighed Dec 26"
      assert_select "[role=status]", text: "Next reminder Jan 09"
      save(every: "custom", days: "365")
      get pet_path(@pet)
      assert_select "[role=status]", text: /December 26, 2027/
    end
  end

  test "every language" do
    log_in_as(@owner)
    I18n.available_locales.each do |locale|
      get pet_path(@pet, locale: locale)
      assert_response :success
      assert_no_match(/translation missing/i, response.body)
    end
  end

  test "only the owner can change it" do
    log_in_as(users(:two))
    save(every: "7")
    assert_redirected_to pets_path

    @pet.household.memberships.create!(user: users(:two), role: :caregiver)
    save(every: "7")
    assert_redirected_to pet_trackers_path(@pet)
    assert_equal 14, @pet.reload.weigh_every_days
  end
end
