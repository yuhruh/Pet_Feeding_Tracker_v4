require "application_system_test_case"

class HealthChecksTest < ApplicationSystemTestCase
  setup do
    @user = users(:one)
    @pet = pets(:one)
    @health_check = health_checks(:one)
  end

  test "visiting the index" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)
    assert_selector "h1", text: "Annual Health Check-up Report"
  end

  test "should create health check" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)
    click_on "Add new report"

    fill_values
    click_on "Save report"

    assert_text "Health check was successfully created"
    assert_equal @health_check.crea, @pet.health_checks.order(:id).last.crea
  end

  test "should update Health check" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)
    find("div[data-target='all']", match: :first).click
    assert_selector "#edit_health_check_#{@health_check.id}"
    find("#edit_health_check_#{@health_check.id}").click

    fill_in "health_check_crea", with: "2.4"
    click_on "Save changes"

    assert_text "Health check was successfully updated"
    assert_equal 2.4, @health_check.reload.crea
  end

  test "the form's chips and headings count the filled boxes as you type" do
    sign_in_as @user
    visit new_pet_health_check_url(locale: I18n.default_locale, pet_id: @pet.id)

    assert_selector "#health_section_kidney h2", text: "Kidney · 0 of 3 filled"
    assert_no_selector "[data-health-form-count='kidney']", text: /\d/
    fill_in "health_check_crea", with: "1.6"
    fill_in "health_check_bun", with: "24"
    assert_selector "#health_section_kidney h2", text: "Kidney · 2 of 3 filled"
    assert_selector "a[href='#health_section_kidney']", text: "Kidney · 2/3"
  end

  private
    def fill_values
      HealthCheck::VALUE_FIELDS.each do |name|
        value = @health_check.public_send(name)
        fill_in "health_check_#{name}", with: value if value.present?
      end
    end

  # test "should destroy Health check" do
  #   sign_in_as @user
  #   visit pet_health_check_url(locale: I18n.default_locale, pet_id: @pet.id)
  #   click_on "Destroy this health check", match: :first

  #   assert_text "Health check was successfully destroyed"
  # end
end
