class Tracker < ApplicationRecord
  # The owner's feedings show on the household's Today timeline.
  include RefreshesHouseholdPages

  belongs_to :pet
  belongs_to :dry_food, optional: true
  has_one :care_event, dependent: :nullify
  before_save { self.brand = brand.downcase }
  before_save { self.description = description.downcase }
  # Only kibble and freeze-dried come out of a food bag; any other feeding
  # keeps no bag, even if the form sent one.
  before_validation { self.dry_food_id = nil unless kibble? || freeze_dried? }

  enum :food_type, { kibble: "Kibble", freeze_dried: "Freeze-Dried", wet: "Wet", other: "Other" }
  HUNGRY_MAP = {
    eat_right_away: "💖 Yes, eat right away",
    ate_a_little: "🔺 No, not really. Ate A Little",
    not_interested: "❌ No, not interested"
  }
  enum :hungry, HUNGRY_MAP

  # A rated meal's favorite score, out of 50: how hungry the pet was (10), how
  # much it loved the food (15), the share of the bowl it ate (15), and 2 for
  # each time it came back to eat, counted up to 5 times. A leftover not yet
  # recorded counts as half the bowl eaten.
  HUNGRY_POINTS = { "eat_right_away" => 10, "ate_a_little" => 5, "not_interested" => 0 }.freeze
  LOVE_POINTS = { "💕" => 15, "🔺" => 5, "❌" => 0 }.freeze
  EATEN_POINTS = 15
  UNKNOWN_EATEN_SHARE = BigDecimal("0.5")
  COME_BACK_POINTS = 2
  COME_BACKS_COUNTED = 5

  # Notes that mark a meal fed at a cat hotel or while boarding.
  HOTEL_KEYWORDS = [ "hotel", "旅館", "貓旅", "boarding", "resort" ].freeze

  # Feedings with a hungry and a love rating.
  scope :rated, -> { where.not(hungry: [ nil, "" ], love: [ nil, "" ]) }
  scope :at_hotel, -> { where(hotel_condition) }
  scope :not_at_hotel, -> { where(arel_table[:note].eq(nil).or(hotel_condition.not)) }

  # Matches a note naming a hotel or boarding (case-insensitive).
  def self.hotel_condition
    HOTEL_KEYWORDS.map { |keyword| arel_table[:note].matches("%#{keyword}%") }.reduce(:or)
  end

  # The comeback count follows the times in come_back_to_eat ("-" means none).
  before_save :count_come_backs, if: :will_save_change_to_come_back_to_eat?
  before_save :score_meal

  validates :food_type, presence: true
  validates :brand, presence: true, length: { minimum: 1, maximum: 50 }
  validates :description, presence: true, length: { minimum: 2, maximum: 100 }
  validates :amount, numericality: true, comparison: { greater_than: 0 }
  validates :left_amount, numericality: true, comparison: { less_than_or_equal_to: :amount }, on: :update, allow_nil: true
  validate :dry_food_belongs_to_pet_owner, if: :will_save_change_to_dry_food_id?


  after_commit :sync_dry_food_inventory, on: [ :create, :update, :destroy ]

  # UTC offset, in seconds, that the app uses to display feed_time in this zone.
  # Rails stores time columns on 2000-01-01 and converts them with that date's
  # offset, so the same offset is used here. Unknown zones fall back to UTC.
  def self.feed_time_offset(timezone)
    zone = ActiveSupport::TimeZone[timezone.to_s] || ActiveSupport::TimeZone["UTC"]
    Time.utc(2000, 1, 1).in_time_zone(zone).utc_offset
  end

  # SQL for feed_time as the local time of day the app shows, for ordering.
  # feed_time is stored in UTC, so without this a 00:20 Taipei feed (16:20 UTC)
  # sorts after 09:25 (01:25 UTC). The shift wraps past midnight, and the offset
  # is an integer computed here, never text from the user.
  def self.local_feed_time_sql(timezone)
    offset = Integer(feed_time_offset(timezone))
    if connection_db_config.adapter.start_with?("sqlite")
      format("time(feed_time, '%+d seconds')", offset)
    else
      "(feed_time + INTERVAL '#{offset} seconds')"
    end
  end

  # SQL that moves feed_time by some seconds within its day (23:00 + 2 h is 01:00).
  def self.shifted_feed_time_sql(seconds)
    seconds = Integer(seconds)
    if connection_db_config.adapter.start_with?("sqlite")
      format("feed_time = '2000-01-01 ' || time(feed_time, '%+d seconds')", seconds)
    else
      "feed_time = feed_time + INTERVAL '#{seconds} seconds'"
    end
  end

  # Latest first by date, then by the local time of day the app shows.
  def self.newest_first(timezone)
    reorder(date: :desc).order(Arel.sql(local_feed_time_sql(timezone)).desc)
  end

  def rated?
    hungry.present? && love.present?
  end

  # The favorite score this meal earns (0 when it is not rated); see HUNGRY_POINTS.
  def compute_favorite_score
    return 0 unless rated?

    points = HUNGRY_POINTS[hungry].to_i + LOVE_POINTS[love.to_s[0]].to_i +
             EATEN_POINTS * eaten_share + COME_BACK_POINTS * [ frequency.to_i, COME_BACKS_COUNTED ].min
    points.round
  end

  # The share of the bowl eaten, 0 to 1.
  def eaten_share
    return UNKNOWN_EATEN_SHARE if left_amount.nil? || amount.to_d <= 0

    ((amount.to_d - left_amount.to_d) / amount.to_d).clamp(0, 1)
  end

  private

  def household_to_refresh = pet&.household

  def count_come_backs
    self.frequency = come_back_to_eat.to_s.split(",").map(&:strip).count { |time| time.present? && time != "-" }
  end

  # result reads "💖 - 💕": the hungry and love ratings' emoji.
  def score_meal
    self.result = rated? ? [ HUNGRY_MAP[hungry.to_sym][0], love[0] ].join(" - ") : nil
    self.favorite_score = compute_favorite_score
  end

  # A tracker may only draw from a food bag of the pet's household.
  # Another household's bag gets the same error as a missing one.
  def dry_food_belongs_to_pet_owner
    return if dry_food_id.blank?

    errors.add(:dry_food_id, :invalid) unless DryFood.exists?(id: dry_food_id, household_id: pet&.household_id)
  end

  def dry_food?
    (kibble? || freeze_dried?) && dry_food.present?
  end

  def amount_less_than_dry_food_left_amount
    return unless amount.present? && dry_food

    dry_food.reload(lock: true)
    if dry_food.left_amount < amount
      errors.add(:amount, :greater_than_left_amount, left_amount: dry_food.left_amount)
    end
  end

  def sync_dry_food_inventory
    dry_food&.update_used_amount!

    if saved_change_to_dry_food_id?
      previous_bag_id = saved_changes[:dry_food_id].first

      if previous_bag_id.present?
        DryFood.find_by(id: previous_bag_id)&.update_used_amount!
      end
    end
  end


  # def update_dry_food_on_create
  #   dry_food&.update_used_amount!
  # end

  # def update_dry_food_on_destroy
  #   # On destroy, the association is still available in memory
  #   dry_food&.update_used_amount!
  # end

  def self.to_csv(collection = nil, timezone = "UTC")
    require "csv"
    records = collection || all
    CSV.generate(headers: true, col_sep: ";") do |csv|
      csv << [ "date", "feed_time", "come_back_to_eat", "food_type", "brand", "description", "amount", "left_amount", "total_ate_amount", "hungry", "love", "result", "note", "weight" ].map { |attr| human_attribute_name(attr) }
      records.each do |tracker|
        csv << CsvSafe.row([
          tracker.date,
          tracker.feed_time&.in_time_zone(timezone)&.strftime("%H:%M"),
          tracker.come_back_to_eat,
          I18n.t("trackers.food_types.#{tracker.food_type}"),
          tracker.brand,
          tracker.description,
          tracker.amount,
          tracker.left_amount,
          tracker.total_ate_amount,
          tracker.hungry.present? ? I18n.t("trackers.hungry_options.#{tracker.hungry}") : nil,
          tracker.love,
          tracker.result,
          tracker.note,
          tracker.weight
        ])
      end
    end
  end
end
