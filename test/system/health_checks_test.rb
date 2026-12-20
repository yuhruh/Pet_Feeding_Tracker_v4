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
    assert_selector "h1", text: "Mystring's health checks"
  end

  test "should create health check" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)
    click_on "Add a health check"

    fill_values
    click_on "Save report"

    assert_text "Health check was successfully created"
    assert_equal @health_check.crea, @pet.health_checks.order(:id).last.crea
  end

  test "should update Health check" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)
    within("#all_latest") { click_on "Edit" }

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

  test "picking an organ by chip or in the picture shows its panel, and a report opens from its date" do
    sign_in_as @user
    visit pet_health_checks_url(locale: I18n.default_locale, pet_id: @pet.id)

    assert_selector "#all", visible: true
    assert_selector "#kidney", visible: :hidden
    click_on "Kidney"
    assert_selector "#kidney", visible: true
    assert_selector "#all", visible: :hidden
    assert_selector "button[aria-pressed=true]", text: "Kidney"
    find(".organ[data-target='liver']").click
    assert_selector "#liver", visible: true
    assert_selector "#kidney", visible: :hidden

    within("#liver") { find("thead a", match: :first).click }
    assert_selector "h1", text: "Health check"
    accept_confirm { click_on "Delete" }
    assert_text "Health check was successfully destroyed"
    assert_not HealthCheck.exists?(@health_check.id)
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
