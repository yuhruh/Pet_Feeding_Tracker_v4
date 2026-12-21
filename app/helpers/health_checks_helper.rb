module HealthChecksHelper
  RANGE_PILL = {
    high: "rounded-full bg-red-100 px-2 py-0.5 font-semibold text-red-700 dark:bg-red-500/15 dark:text-red-300",
    low: "rounded-full bg-sky-100 px-2 py-0.5 font-semibold text-sky-700 dark:bg-sky-500/15 dark:text-sky-300"
  }.freeze
  RANGE_TEXT = {
    high: "font-semibold text-red-600 dark:text-red-400",
    low: "font-semibold text-sky-600 dark:text-sky-400"
  }.freeze
  RANGE_ARROW = { high: "↑", low: "↓" }.freeze

  # A value's short name and unit, from its label: "CREA(mg/dL)" → ["CREA", "mg/dL"].
  def health_value_parts(field)
    label = HealthCheck.human_attribute_name(field)
    label.match(/\A(.+?)\s*\((.+)\)\z/)&.captures || [ label, nil ]
  end

  # "0.8 – 2.4 mg/dL", or nil for a value without a range.
  def health_range_text(field)
    low, high = HealthCheck::REFERENCE_RANGES[field.to_sym]
    return unless low

    [ "#{health_number(low)} – #{health_number(high)}", health_value_parts(field).last ].compact.join(" ")
  end

  def health_number(value)
    value.is_a?(Numeric) ? number_with_precision(value, precision: 2, strip_insignificant_zeros: true) : value.to_s
  end

  # The value, red with ↑ above its range and blue with ↓ below; pill: in a rounded badge.
  def health_value_tag(field, value, pill: false)
    return tag.span("—", class: "text-slate-400 dark:text-slate-500") if value.blank?

    status = HealthCheck.range_status(field, value)
    return tag.span(health_number(value)) unless status

    tag.span(class: (pill ? RANGE_PILL : RANGE_TEXT)[status]) do
      safe_join([ health_number(value), tag.span(RANGE_ARROW[status], aria: { hidden: true }),
                  tag.span(" #{t("health_checks.index.status.#{status}")}", class: "sr-only") ], pill ? " " : "")
    end
  end

  # How a value moved since the previous report that has it: "▲ 0.4 from 1.1", "first time", or nil (written results).
  def health_change_text(field, value, earlier_reports)
    return if HealthCheck::TEXT_FIELDS.include?(field.to_sym)

    previous = earlier_reports.lazy.map { |report| report[field] }.find(&:present?)
    return t("health_checks.index.first_time") if previous.nil?

    diff = (value.to_f - previous.to_f).round(2)
    arrow = diff.positive? ? "▲" : (diff.negative? ? "▼" : "=")
    t("health_checks.index.change_html", arrow: arrow, diff: health_number(diff.abs), previous: health_value_tag(field, previous))
  end

  # 🍽️ means meals elsewhere, so the stomach's picture is chosen here, not in EMOJI_IMAGES.
  def organ_emoji(organ)
    return picture_icon("stomach_icon.png") if organ.to_sym == :stomach
    emoji_icon(HealthCheck::ORGAN_EMOJI.fetch(organ.to_sym))
  end
end
