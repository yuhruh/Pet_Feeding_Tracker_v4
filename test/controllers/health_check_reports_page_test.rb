require "test_helper"

# The health reports page (picture, organ chips, Latest card, a table of every report)
# and a report's own page.
class HealthCheckReportsPageTest < ActionDispatch::IntegrationTest
  L = { locale: I18n.default_locale }.freeze

  setup do
    @owner = users(:one)
    @pet = pets(:one)
    @pet.health_checks.destroy_all
    @older = @pet.health_checks.create!(exam_date: Date.new(2023, 6, 10), crea: 1.1, bun: 38, alb: 2.9, glob: 4.0, wbc: 9.4)
    @middle = @pet.health_checks.create!(exam_date: Date.new(2024, 7, 6), wbc: 12.1)
    @latest = @pet.health_checks.create!(exam_date: Date.new(2025, 7, 12), crea: 1.5, bun: 29, phos: 4.5, alb: 3.3, glob: 4.7,
                                         wbc: 19.8, alt: 142, felv: "Negative")
    log_in_as(@owner)
  end

  test "chips and picture spots for every organ; All shows first" do
    get pet_health_checks_url(@pet, **L)

    assert_response :success
    assert_select "h1", text: /Mystring's health checks/
    chips = css_select("button[data-organ-tabs-target=chip]").map { |chip| chip["data-target"] }
    assert_equal %w[all liver kidney pancreas stomach heart blood other], chips
    assert_select "button[data-target=all][aria-pressed=true]"
    assert_select "div.organ[data-target=kidney]"
    assert_select "section#all:not([hidden])"
    assert_select "section#kidney[hidden]"
  end

  test "Latest for one organ: in range, with each change since the result before" do
    get pet_health_checks_url(@pet, **L)

    assert_select "#kidney_latest", text: /All 5 values in range/
    assert_select "#kidney_latest", text: /BUN\s*▼ 9 from 38↑/
    assert_select "#kidney_latest", text: /CREA\s*▲ 0.4 from 1.1/
    assert_select "#kidney_latest", text: /PHOS\s*first time/
    assert_select "#kidney_latest a[href='#{pet_health_check_path(@pet, @latest, **L)}']", text: "Open report"
    assert_select "#kidney_latest a[href='#{edit_pet_health_check_path(@pet, @latest, **L)}']", text: "Edit"
  end

  test "Latest for All lists only the values out of range" do
    get pet_health_checks_url(@pet, **L)

    assert_select "#all_latest", text: /2 of 8 values out of range/
    assert_select "#all_latest img[src*=warning_icon]", count: 1
    assert_select "#all_latest", text: /WBC.*Blood count.*2.87 – 17.02.*19.8/m
    assert_select "#all_latest", text: /ALT.*Liver.*142/m
    assert_select "#all_latest", text: /CREA/, count: 0
  end

  test "the table: newest report first, dates open reports, untested values left out, out of range marked" do
    get pet_health_checks_url(@pet, **L)

    dates = css_select("#kidney thead a").map { |link| link.text.strip }
    assert_equal %w[2025-07-12 2024-07-06 2023-06-10], dates
    assert_select "#kidney thead a[href='#{pet_health_check_path(@pet, @older, **L)}']"
    rows = css_select("#kidney tbody th").map { |row| row.text.squish.split.first }
    assert_equal %w[CREA BUN PHOS ALB GLOB], rows
    assert_select "#kidney tbody td span.text-red-600", text: /38/
    assert_select "#heart", text: /No values for this organ in any report yet/
    assert_select "#all p", text: /Blood count/
    assert_select "#all p", text: /Electrolytes/, count: 0
  end

  test "no reports yet" do
    @pet.health_checks.destroy_all
    get pet_health_checks_url(@pet, **L)

    assert_select "#health_checks", text: /No health checks for Mystring yet/
    assert_select "[data-controller=organ-tabs]", count: 0
  end

  test "a report's page lists its values by body system with Edit and Delete" do
    get pet_health_check_url(@pet, @latest, **L)

    assert_response :success
    assert_select "#blood_values", text: /WBC.*19.8/m
    assert_select "#kidney_values", text: /CREA.*0.8 – 2.4 mg\/dL.*1.5/m
    assert_select "#infections_values", text: /FeLV.*Negative/m
    assert_select "#electrolytes_values", count: 0
    assert_select "a[href='#{edit_pet_health_check_path(@pet, @latest, **L)}']", text: "Edit"
    assert_select "form[action='#{pet_health_check_path(@pet, @latest, **L)}'] button", text: "Delete"
  end
end
