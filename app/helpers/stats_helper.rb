module StatsHelper
  # The public pages whose visits are counted (PageVisit), by "controller#action".
  VISIT_PAGES = {
    "pages#hero_section" => "home", "pages#about" => "about", "pages#doc" => "guide", "pages#doc_topic" => "guide",
    "pages#privacy" => "privacy", "pages#terms" => "terms", "sessions#new" => "sign_in", "registrations#new" => "sign_up",
    "household_joins#show" => "invitation"
  }.freeze
  STATS_FEATURE_ICONS = {
    meals: "nav_trackers_icon.png", fed: "fed_icon.png", weight: "weight_scale_icon.png", litter: "toilet_icon.png", water: "water_bowl_icon.png",
    meds: "meds_icon.png", health_reports: "pet_health_check_icon.png", vet_visits: "stethoscope_icon.png", food_bags: "kibble_icon.png"
  }.freeze

  def visit_page = VISIT_PAGES["#{controller_path}##{action_name}"]

  # Bars of one color, a day, 7 days or a month each (echart_controller.js, plain).
  def stats_chart_options(name, stats, counts)
    { plain: true, xAxis: { type: "category", data: stats.buckets.map { |days| stats_bucket_label(days.first, stats.unit) } },
      yAxis: { type: "value", minInterval: 1 }, series: [ { name: name, role: "wet", type: "bar", barMaxWidth: 44, data: counts } ] }
  end

  def stats_bucket_label(date, unit) = date.strftime(unit == :month ? "%Y/%-m" : "%-m/%-d")

  def stats_change(tile)
    return tag.p(t("stats.show.no_change"), class: "text-xs #{settings_class(:muted)}") if tile.change.zero?

    up = tile.change.positive?
    tag.p(t("stats.show.#{up ? 'more' : 'fewer'}", formatted: number_with_delimiter(tile.change.abs)),
          class: "text-xs #{up ? 'text-green-700 dark:text-green-400' : 'text-amber-700 dark:text-amber-400'}")
  end

  def stats_source_name(source)
    return t("stats.show.source_unknown") if source.nil?

    { "linkedin" => "LinkedIn", "line" => "LINE", "x" => "X", "youtube" => "YouTube", "github" => "GitHub", "duckduckgo" => "DuckDuckGo" }
      .fetch(source) { PageVisit::SOURCES.key?(source) ? source.capitalize : source }
  end
end
