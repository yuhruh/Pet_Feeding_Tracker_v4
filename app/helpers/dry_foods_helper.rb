# The dry food cards: grams as "29 g" or "1.08 kg", how full a bag is, and when it runs out.
module DryFoodsHelper
  TYPE_EMOJI = { "kibble" => "🥣", "freeze_dried" => "🧊" }.freeze
  # Days left: red at this many or fewer, amber at AMBER_DAYS or fewer, green after.
  RED_DAYS = 3
  AMBER_DAYS = 7
  QUICK_SIZES = [ 300, 1000, 1500, 2000, 1361 ].freeze # 1361 g is a 3 lb bag

  def bag_grams(value)
    grams = value.to_d
    return "#{number_with_precision(grams / 1000, precision: 2, strip_insignificant_zeros: true)} kg" if grams >= 1000
    "#{grams.round} g"
  end

  def quick_size_label(grams) = grams == 1361 ? "3 lb" : bag_grams(grams)

  # What the bag holds now, new bag plus what was kept from the old one.
  def bag_percent_left(food)
    full = food.amount.to_d + food.carried_over_amount.to_d
    return 0 unless full.positive?
    ((food.left_amount.to_d / full) * 100).round.clamp(0, 100)
  end

  # { level: :red/:amber/:green/:none, days:, label: } for the bar and "Runs out".
  def bag_run_out(food, today)
    return { level: :red, days: 0, label: t("dry_foods.index.empty") } if food.left_amount && food.left_amount.to_d <= 0 && food.total_ate_amount.to_d.positive?
    return { level: :none, days: nil, label: t("dry_foods.index.not_fed") } unless food.days_remaining

    days = (food.days_remaining - today).to_i
    level = days <= RED_DAYS ? :red : (days <= AMBER_DAYS ? :amber : :green)
    label = if days <= 0 then t("dry_foods.index.today")
    elsif days == 1 then t("dry_foods.index.tomorrow")
    else l(food.days_remaining, format: t("trackers.index.short_date_format"))
    end
    { level: level, days: days, label: label }
  end

  BAR_COLORS = { red: "bg-red-500", amber: "bg-amber-500", green: "bg-emerald-500", none: "bg-slate-400" }.freeze
  TEXT_COLORS = { red: "text-red-600 dark:text-red-400", amber: "text-amber-600 dark:text-amber-400",
                  green: "text-emerald-600 dark:text-emerald-400", none: "text-slate-500 dark:text-slate-400" }.freeze
end
