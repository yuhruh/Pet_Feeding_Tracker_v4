require "test_helper"

class ChartsHelperTest < ActionView::TestCase
  # Ten days in a row: wet 100 g a day (a hotel day on the 2nd), dry 20 g, and two weights.
  def chart_data(wet_hotel: { "26/09/02" => 50.0 }, dry_hotel: {})
    dates = (1..10).map { |day| format("26/09/%02d", day) }
    series = ->(grams, extra = {}) { dates.to_h { |date| [ date, extra.fetch(date, grams) ] } }
    [
      { name: "Wet Food (g)", data: series.(100.0, wet_hotel.transform_values { 50.0 }) },
      { name: "Wet (Hotel)", data: dates.to_h { |date| [ date, wet_hotel.fetch(date, 0.0) ] } },
      { name: "Dry Food (g)", data: series.(20.0) },
      { name: "Dry (Hotel)", data: dates.to_h { |date| [ date, dry_hotel.fetch(date, 0.0) ] } },
      { name: "Weight (kg)", data: { "26/09/03" => 7.3, "26/09/09" => 7.41666 }, type: "line" }
    ]
  end

  def options(**args) = amount_chart_options(chart_data(**args), min_weight: 6.5, max_weight: 8.0)
  def series(options, role) = options[:series].find { |series| series[:role] == role }

  test "a hotel series shows only when there were hotel days" do
    roles = options[:series].map { |series| series[:role] }
    assert_equal %w[wet wet_hotel dry wet_avg dry_avg weight], roles
  end

  test "wet and dry each get a 7-day average, hotel days included, from the 7th day on" do
    chart = options
    assert_equal [ nil ] * 6 + [ 100.0 ] * 4, series(chart, "wet_avg")[:data], "the hotel day's 50 + 50 g counts as wet"
    assert_equal [ nil ] * 6 + [ 20.0 ] * 4, series(chart, "dry_avg")[:data]
    assert_equal "Wet 7-day avg", series(chart, "wet_avg")[:name]
  end

  test "the average skips days without records instead of counting them as nothing" do
    data = chart_data
    data[0..3].each { |series| series[:data].delete("26/09/05") }
    data[0][:data]["26/09/08"] = 170.0
    wet = series(amount_chart_options(data, min_weight: 6.5, max_weight: 8.0), "wet_avg")[:data]
    assert_equal 9, wet.size
    # The 8th (index 6) averages the 2nd-8th without the 5th: 6 days, one at 170 g.
    assert_equal 111.7, wet[6]
  end

  test "the latest weight is written at the end of the line" do
    weight = series(options, "weight")
    assert_equal 7.3, weight[:data][2]
    assert_equal 7.42, weight[:data][8][:value]
    assert_equal "{c} kg", weight[:data][8][:label][:formatter]
    assert_nil weight[:data][9]
  end
end
