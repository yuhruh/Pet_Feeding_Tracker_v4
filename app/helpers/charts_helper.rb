# ECharts options for the trackers charts, drawn by echart_controller.js, which
# adds the colors for light or dark mode, the tooltip units and the zoom slider.
module ChartsHelper
  # Each series' role, in TrackersCalculable's chart_data order; echart_controller.js
  # colors them by role for light or dark mode (soft teal for wet, amber for dry).
  FOOD_ROLES = %w[wet wet_hotel dry dry_hotel].freeze
  AVERAGE_DAYS = 7

  # The four food series stacked by day (a hotel series only when there were hotel
  # days), a dashed 7-day average each for wet and dry, and the weight line on its
  # own axis with the latest weight written at its end.
  # data is TrackersCalculable's chart_data: four { name:, data: { "yy/mm/dd" => g } } and the weight last.
  def amount_chart_options(data, min_weight:, max_weight:)
    *food, weight = data
    dates = food.first[:data].keys
    bars = food.zip(FOOD_ROLES).filter_map do |series, role|
      next if role.end_with?("hotel") && series[:data].values.none?(&:positive?)
      { name: series[:name], role: role, type: "bar", stack: "amount", barCategoryGap: "30%", data: series[:data].values, unit: "g" }
    end
    averages = { wet: food[0..1], dry: food[2..3] }.map do |kind, parts|
      daily = dates.index_with { |date| parts.sum { |series| series[:data][date].to_f } }
      { name: t("trackers.chart.#{kind}_average"), role: "#{kind}_avg", type: "line", smooth: true, symbol: "none", z: 4,
        lineStyle: { width: 2.5, type: "dashed" }, data: rolling_average(daily), unit: "g" }
    end
    {
      xAxis: { type: "category", data: dates },
      yAxis: [
        { type: "value", name: t("trackers.index.chart_v_axis_amount") },
        { type: "value", name: t("trackers.index.chart_v_axis_weight"), nameTextStyle: { align: "right" }, min: min_weight, max: max_weight, interval: weight_interval(max_weight - min_weight), splitLine: { show: false } }
      ],
      series: bars + averages +
        [ { name: weight[:name], role: "weight", type: "line", yAxisIndex: 1, data: weight_points(dates, weight[:data]), connectNulls: true,
            symbol: "circle", symbolSize: 9, z: 5, lineStyle: { width: 3 }, itemStyle: { borderWidth: 2 }, unit: "kg" } ]
    }
  end

  def care_chart_options(care)
    {
      color: CareChart::COLORS,
      # Every other day shaded, so each day's group of bars reads as one.
      xAxis: { type: "category", data: care.dates.map { |date| date.strftime("%y/%m/%d") }, splitArea: { show: true, interval: 0 } },
      yAxis: { type: "value", minInterval: 1 },
      series: care.series.map { |series| { name: series[:name], type: "bar", barGap: "10%", data: series[:data].values } }
    }
  end

  private

  # Each day's average over the last 7 calendar days with records, or nil until
  # the chart has 7 days behind it. daily is { "yy/mm/dd" => g } in date order.
  def rolling_average(daily)
    days = daily.map { |key, grams| [ Date.strptime(key, "%y/%m/%d"), grams ] }
    first = days.first&.first
    start, sum = 0, 0.0
    days.each_with_index.map do |(date, grams), index|
      sum += grams
      while days[start].first <= date - AVERAGE_DAYS
        sum -= days[start].last
        start += 1
      end
      (sum / (index - start + 1)).round(1) if date - first >= AVERAGE_DAYS - 1
    end
  end

  # Even steps on the weight axis: half a kilo, or more on a wide range.
  def weight_interval(span)
    if span <= 3 then 0.5 elsif span <= 6 then 1 else 5 end
  end

  # The weights by day, with the latest one labelled ("7.4 kg").
  def weight_points(dates, weights)
    points = dates.map { |date| weights[date]&.round(2) }
    last = points.rindex { |kg| !kg.nil? }
    points[last] = { value: points[last], label: { show: true, position: "top", align: "right", offset: [ 6, -2 ], fontWeight: "bold", formatter: "{c} kg" } } if last
    points
  end
end
