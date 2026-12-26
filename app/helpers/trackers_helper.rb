module TrackersHelper
  # temperature: only the days whose high is in a range ("10..21", from the temperature card).
  TRACKER_LIST_PARAMS = %i[q food_type brand description note temperature range start_date end_date].freeze
  # The two ranges the temperature card compares; they don't narrow the list.
  COMPARISON_PARAMS = %i[cooler warmer].freeze

  # The search, chart range and per-page controls are separate GET forms, so each
  # sends only its own fields. Hidden copies of the others' current values keep
  # one form from wiping out what the others set.
  def hidden_list_params(form, *keys)
    safe_join(keys.filter_map do |key|
      value = key == :per_page ? current_per_page : params[key]
      form.hidden_field(key, value: value, id: nil) if value.present?
    end)
  end

  # The controller remembers the chosen per page in the session.
  def current_per_page
    choices = TrackersCalculable::PER_PAGE_CHOICES
    [ params[:per_page].to_s.to_i, session[:per_page].to_i ].find { |value| choices.include?(value) } || 10
  end

  # The search keywords and chart range now applied to the list, for exporting
  # only those records. "All time" isn't a filter.
  def tracker_filter_params
    filters = params.slice(*TRACKER_LIST_PARAMS).permit(*TRACKER_LIST_PARAMS).to_h.compact_blank
    filters.delete("range") if filters["range"] == "all"
    filters.except!("start_date", "end_date") unless filters["range"] == "custom"
    filters.symbolize_keys
  end

  # The Favorite List's comparison line: how far a food's score is from the
  # pet's usual score for that food type. Green for a favorite, orange below usual.
  # Favorite foods are grouped in this order; each group's heading has its emoji.
  FAVORITE_TYPE_ORDER = %w[wet kibble freeze_dried other].freeze
  FAVORITE_TYPE_EMOJI = { "wet" => "🥫", "kibble" => "🥣", "freeze_dried" => "🧊", "other" => "🍽️" }.freeze

  # "▲ 6.7" against the usual score for the food's type; the full sentence is its title.
  def favorite_vs_usual(food)
    key = if food[:vs_usual].positive? then :above
    elsif food[:vs_usual].negative? then :below
    else :same
    end
    css = { above: "text-emerald-600 dark:text-emerald-400", below: "text-orange-600 dark:text-orange-400", same: settings_class(:muted) }.fetch(key)
    text = key == :same ? "=" : "#{key == :above ? "▲" : "▼"} #{format("%.1f", food[:vs_usual].abs)}"
    sentence = t("trackers.favorite_food.vs_usual.#{key}", type: t("trackers.food_types.#{food[:food_type]}", default: food[:food_type].to_s),
                 usual: format("%.1f", food[:usual]), diff: format("%.1f", food[:vs_usual].abs))
    tag.span(text, class: "whitespace-nowrap font-semibold #{css}", title: sentence)
  end

  # The score out of 50 as a bar, colored like the meal scores, with a tick at the
  # usual score for the food's type.
  def favorite_bar(food, height: "h-1.5")
    share = ->(score) { (score.to_f / 50 * 100).clamp(0, 100).round(1) }
    color = if food[:score] >= 30 then "bg-emerald-500" elsif food[:score] >= 15 then "bg-amber-400" else "bg-rose-400" end
    label = t("trackers.favorite_food.list.bar_label", score: format("%.1f", food[:score]), usual: format("%.1f", food[:usual]))
    tag.div(class: "relative #{height} rounded-full bg-slate-200 dark:bg-slate-700", role: "img", aria: { label: label }) do
      tag.div(class: "#{height} rounded-full #{color}", style: "width: #{share.(food[:score])}%") +
        tag.div(class: "absolute -top-1 -bottom-1 w-0.5 rounded bg-slate-600 dark:bg-slate-200", style: "left: #{share.(food[:usual])}%")
    end
  end

  # How many meals a food's score comes from and since when, plus why it may
  # not say much yet (a meal or two) or why it is a favorite at the usual score.
  def favorite_meals_line(food)
    parts = [ t("trackers.favorite_food.meals", count: food[:count], date: food[:first_date]) ]
    parts << t("trackers.favorite_food.hints.few_meals") if food[:count] < Pet::FAVORITE_PRIOR_MEALS
    parts << t("trackers.favorite_food.hints.only_of_type", type: t("trackers.food_types.#{food[:food_type]}")) if food[:only_of_type]
    parts.join(" · ")
  end

  # Each bag's last feeding of this cat, for the new-feeding form: the bowl may
  # still hold its leftover, which the new feeding tops up.
  def last_bag_feedings(pet)
    timezone = Current.user.timezone
    pet.household.dry_foods.filter_map do |bag|
      last = bag.newest_feeding_for(pet) or next
      when_fed = [ last.date&.strftime("%m/%d"), last.feed_time&.in_time_zone(timezone)&.strftime("%H:%M") ].compact.join(" ")
      [ bag.id, { amount: last.amount.to_f, left_amount: last.left_amount&.to_f, discarded: last.leftover_discarded, when: when_fed } ]
    end.to_h
  end

  def set_current_time
    Time.zone = Current.user.timezone
    Time.current.strftime("%H:%M")
  end

  def set_current_date
    Time.zone = Current.user.timezone
    Date.current.strftime("%Y-%m-%d")
  end

  # The list's search, range and paging values, changed by overrides, for links
  # that switch one of them (a range button, a food type) and keep the rest.
  def tracker_list_link_params(**overrides)
    kept = [ *TRACKER_LIST_PARAMS, *COMPARISON_PARAMS, :per_page ]
    params.slice(*kept).permit(*kept).to_h.symbolize_keys
          .merge(overrides).compact_blank
  end

  # What a meal still needs, for its label in the list (the same rules as the old
  # table's row colors): its revisit times, its leftover, or hungry/love.
  def meal_status(tracker)
    if tracker.come_back_to_eat.blank? then :needs_revisits
    elsif tracker.total_ate_amount.blank? then :needs_leftover
    elsif tracker.result.blank? || tracker.hungry.blank? then :needs_details
    end
  end

  # Unfinished meals are listed first, under their own heading.
  def unfinished_meal?(tracker)
    tracker.come_back_to_eat.blank? || tracker.left_amount.nil?
  end

  MEAL_STATUS_CLASSES = {
    needs_revisits: "bg-yellow-100 text-yellow-800 dark:bg-yellow-500/15 dark:text-yellow-300",
    needs_leftover: "bg-rose-100 text-rose-700 dark:bg-rose-500/15 dark:text-rose-300",
    needs_details: "bg-sky-100 text-sky-800 dark:bg-sky-500/15 dark:text-sky-300",
    new_food: "bg-orange-100 text-orange-700 dark:bg-orange-500/15 dark:text-orange-300"
  }.freeze

  def meal_pill(key)
    tag.span(t("trackers.index.status.#{key}"),
             class: "inline-flex items-center whitespace-nowrap rounded-full px-2 py-0.5 text-xs font-medium #{MEAL_STATUS_CLASSES.fetch(key)}")
  end

  FOOD_TYPE_CLASSES = {
    "wet" => "bg-sky-100 text-sky-800 dark:bg-sky-500/15 dark:text-sky-300",
    "kibble" => "bg-amber-100 text-amber-800 dark:bg-amber-500/15 dark:text-amber-300",
    "freeze_dried" => "bg-violet-100 text-violet-800 dark:bg-violet-500/15 dark:text-violet-300"
  }.freeze

  def food_type_badge(food_type)
    key = food_type.to_s.downcase
    tag.span(t("trackers.food_types.#{key}", default: food_type.to_s),
             class: "shrink-0 rounded-md px-2 py-0.5 text-xs font-medium #{FOOD_TYPE_CLASSES.fetch(key, "bg-slate-100 text-slate-700 dark:bg-slate-700 dark:text-slate-200")}")
  end

  # Green for a meal it loved, amber for so-so, red below that (scores are out of 50).
  def favorite_score_class(score)
    if score.to_i >= 30 then "text-emerald-600 dark:text-emerald-400"
    elsif score.to_i >= 15 then "text-amber-600 dark:text-amber-400"
    else "text-rose-600 dark:text-rose-400"
    end
  end

  # A bar under "45.2 / 70 g": how much of the bowl it ate.
  def eaten_bar(tracker)
    share = tracker.amount.to_f.positive? ? (tracker.total_ate_amount.to_f / tracker.amount.to_f * 100).clamp(0, 100).round : 0
    color = if share >= 50 then "bg-emerald-500" elsif share >= 20 then "bg-amber-400" else "bg-rose-400" end
    tag.div(class: "mt-1 h-1.5 w-full max-w-24 rounded-full bg-slate-200 dark:bg-slate-700") do
      tag.div(class: "h-1.5 rounded-full #{color}", style: "width: #{share}%")
    end
  end

  # "Today · 18 Dec", "Yesterday · 17 Dec", "Tue · 16 Dec"; with_year (the meal list,
  # under its year bands) adds the year: "Today · 18 Dec 2026", "Tue · 16 Dec 2025".
  def meal_day_heading(date, today, with_year: false)
    day = l(date, format: t(with_year ? "trackers.index.day_year_format" : "trackers.index.day_format"))
    case date
    when today then t("trackers.index.today_heading", day: day)
    when today - 1 then t("trackers.index.yesterday_heading", day: day)
    else l(date, format: t(with_year ? "trackers.index.weekday_year_format" : "trackers.index.weekday_format"))
    end
  end

  # "🌡️ 34° / 24°" beside a day's date, with "forecast" until that day is over.
  def day_temperature(day)
    return unless day

    label = t("weather.high_low", high: day.high, low: day.low)
    tag.span(class: "ml-1.5 inline-block whitespace-nowrap font-medium normal-case text-orange-700 dark:text-orange-300", data: { day_temperature: true }) do
      safe_join([ tag.span("🌡️", aria: { hidden: true }), tag.span(label, class: "sr-only"),
                  tag.span("#{day.high}° / #{day.low}°", aria: { hidden: true }), (t("weather.forecast") if day.forecast) ].compact, " ")
    end
  end

  # The hungry answer without its "Yes, " / "No, " start, for the list's small print.
  def short_hungry(tracker)
    t("trackers.index.hungry_short.#{tracker.hungry}") if tracker.hungry.present?
  end

  # The times a cat came back to its bowl, in the order they happened: counted from the
  # meal time, so for a 20:39 meal "08:19, 21:13, 23:57" reads 21:13, 23:57, 08:19.
  # "-" (didn't come back) stays as it is; parts that aren't times go last.
  def revisit_times(tracker)
    times = tracker.come_back_to_eat.to_s.split(",").map(&:strip).reject(&:blank?)
    meal = tracker.feed_time && (tracker.feed_time.hour * 60 + tracker.feed_time.min)
    times.each_with_index.sort_by do |time, index|
      match = /\A(\d{1,2}):(\d{2})\z/.match(time)
      next [ 1, index ] unless match

      minutes = match[1].to_i * 60 + match[2].to_i
      [ 0, meal ? (minutes - meal) % 1440 : minutes, index ]
    end.map(&:first)
  end

  # A day heading's small print: "8 meals · ● wet 120.5 g · ● dry 20.4 g", with the
  # dots in the Wet/Dry today tiles' colors. A part shows only on a day with that kind
  # of meal (wet/dry nil otherwise); a day of only "Other" food keeps "X g eaten".
  def day_total_line(totals)
    meals = t("trackers.index.meals_count", count: totals[:count], formatted: totals[:count])
    parts = { wet: "bg-[#5bb5aa] dark:bg-[#4fa69c]", dry: "bg-[#ecc06a] dark:bg-[#d9ad57]" }.filter_map do |kind, color|
      next if totals[kind].nil?

      tag.span(class: "inline-flex items-center gap-1") do
        tag.span(class: "inline-block h-2 w-2 rounded-full #{color}", aria: { hidden: true }) + t("trackers.index.day_#{kind}", grams: grams(totals[kind]))
      end
    end
    return t("trackers.index.day_total", meals: meals, grams: grams(totals[:eaten])) if parts.empty?

    safe_join([ meals, *parts ], " · ")
  end

  # The same totals as TrackersController#day_totals, from one day's meals on this page.
  def day_totals_of(meals)
    eaten = ->(list) { list.sum { |meal| meal.total_ate_amount.to_f } if list.any? }
    { count: meals.size, eaten: eaten.(meals).to_f,
      wet: eaten.(meals.select(&:wet?)), dry: eaten.(meals.select { |meal| meal.kibble? || meal.freeze_dried? }) }
  end

  # Grams without a needless ".0": 45.2, 70.
  def grams(value)
    number_with_precision(value.to_f, precision: 1, strip_insignificant_zeros: true)
  end

  # Row colors of the public share page's table.
  def tracker_row_class(tracker)
    classes = [ first_occurrence?(tracker) ? "text-orange-600" : "text-sky-700" ]
    if tracker.come_back_to_eat.blank?
      classes << "bg-yellow-100"
    elsif tracker.total_ate_amount.blank?
      classes << "bg-red-100"
    elsif tracker.result.blank? || tracker.hungry.blank?
      classes << "bg-blue-200"
    end
    classes.join(" ")
  end

  def first_occurrence?(tracker)
    @first_occurrence_ids ||= {}
    @first_occurrence_ids[tracker.pet_id] ||= begin
      local_feed_time = Tracker.local_feed_time_sql(tracker.pet.timezone)
      tracker.pet.trackers.select(:id, :brand, :description, :pet_id, :date, :feed_time).order(Arel.sql("date ASC, #{local_feed_time} ASC, id ASC")).to_a.group_by do |t|
        [ t.brand.to_s.downcase.strip, normalize_description(t.description) ]
      end.map { |_, group| group.first.id }
    end
    @first_occurrence_ids[tracker.pet_id].include?(tracker.id)
  end

  private

  def normalize_description(desc)
    # Ignore x2, x3, etc. (including the × symbol, spaces, and parentheses) at the end of the description
    desc.to_s.gsub("（", "(").gsub("）", ")").gsub(/\s*[\(\s]*[xX×]\s*\d+[\)\s]*\z/, "").squish.downcase
  end
end
