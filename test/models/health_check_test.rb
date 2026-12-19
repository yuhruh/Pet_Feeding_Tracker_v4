require "test_helper"

class HealthCheckTest < ActiveSupport::TestCase
  test "the form's sections hold every value column exactly once, and only those the controller saves" do
    columns = HealthCheck.column_names.map(&:to_sym) - %i[id pet_id exam_date created_at updated_at]

    assert_equal columns.sort, HealthCheck::VALUE_FIELDS.sort
    assert_equal HealthCheck::VALUE_FIELDS.size, HealthCheck::VALUE_FIELDS.uniq.size
    assert_equal HealthCheck::FORM_SECTIONS.keys, HealthCheck::SECTION_EMOJI.keys
    assert_empty HealthCheck::TEXT_FIELDS - HealthCheck::VALUE_FIELDS
  end
end
