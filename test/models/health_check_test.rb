require "test_helper"

class HealthCheckTest < ActiveSupport::TestCase
  test "the form's sections hold every value column exactly once, and only those the controller saves" do
    columns = HealthCheck.column_names.map(&:to_sym) - %i[id pet_id exam_date created_at updated_at]

    assert_equal columns.sort, HealthCheck::VALUE_FIELDS.sort
    assert_equal HealthCheck::VALUE_FIELDS.size, HealthCheck::VALUE_FIELDS.uniq.size
    assert_equal HealthCheck::FORM_SECTIONS.keys, HealthCheck::SECTION_EMOJI.keys
    assert_empty HealthCheck::TEXT_FIELDS - HealthCheck::VALUE_FIELDS
  end

  test "reference ranges and the reports page's organs name real values" do
    assert_empty HealthCheck::REFERENCE_RANGES.keys - HealthCheck::VALUE_FIELDS
    assert_empty HealthCheck::ORGANS.values.flatten - HealthCheck::VALUE_FIELDS
    assert_equal [ :all ] + HealthCheck::ORGANS.keys, HealthCheck::ORGAN_EMOJI.keys
    HealthCheck::REFERENCE_RANGES.each { |field, (low, high)| assert_operator low, :<, high, field }
  end

  test "range_status: high above the range, low below it, nil inside, blank or without a range" do
    assert_equal :high, HealthCheck.range_status(:bun, 38)
    assert_equal :low, HealthCheck.range_status(:bun, 15.9)
    assert_nil HealthCheck.range_status(:bun, 36)
    assert_nil HealthCheck.range_status(:bun, nil)
    assert_nil HealthCheck.range_status(:felv, "Positive")
  end
end
