module TrackersHelper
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
    filters = params.slice(:food_type, :brand, :description, :note, :range, :start_date, :end_date).permit(:food_type, :brand, :description, :note, :range, :start_date, :end_date).to_h.compact_blank
    filters.delete("range") if filters["range"] == "all"
    filters.except!("start_date", "end_date") unless filters["range"] == "custom"
    filters.symbolize_keys
  end

  # The Favorite List's comparison line: how far a food's score is from the
  # pet's usual score for that food type. Green for a favorite, orange below usual.
  def favorite_vs_usual(food)
    key = if food[:vs_usual].positive? then :above
    elsif food[:vs_usual].negative? then :below
    else :same
    end
    css = if food[:favorite] then "text-green-700 font-semibold"
    elsif key == :below then "text-orange-700"
    else "text-gray-600"
    end
    text = t("trackers.favorite_food.vs_usual.#{key}", type: t("trackers.food_types.#{food[:food_type]}"),
             usual: format("%.1f", food[:usual]), diff: format("%.1f", food[:vs_usual].abs))
    tag.div(text, class: css)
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

  def tracker_row_class(tracker)
    classes = []

    if first_occurrence?(tracker)
      classes << "text-orange-600"
    else
      classes << "text-sky-700"
    end

    if tracker.come_back_to_eat.blank?
      classes << "bg-yellow-100"
    elsif tracker.total_ate_amount.blank?
      classes << "bg-red-100"
    elsif tracker.result.blank? || tracker.hungry.blank?
      classes << "bg-blue-200"
    end
    classes.join(" ")
  end

  private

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

  def normalize_description(desc)
    # Ignore x2, x3, etc. (including the × symbol, spaces, and parentheses) at the end of the description
    desc.to_s.gsub("（", "(").gsub("）", ")").gsub(/\s*[\(\s]*[xX×]\s*\d+[\)\s]*\z/, "").squish.downcase
  end
end
