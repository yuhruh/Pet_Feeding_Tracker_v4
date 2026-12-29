class Pet < ApplicationRecord
  # How long a new share link works. nil means until it is turned off or replaced.
  SHARE_DURATIONS = { "never" => nil, "1_day" => 1.day, "7_days" => 7.days, "30_days" => 30.days }.freeze
  # How far back a kibble counts as a current favorite for the monthly price check.
  FAVORITE_KIBBLE_WINDOW = 4.months
  # A food's score is the average of its meals' favorite scores, where a meal
  # counts half as much for every FAVORITE_HALF_LIFE_DAYS it is older than the
  # pet's latest rated meal, plus FAVORITE_PRIOR_MEALS meals at the pet's usual
  # score for that food type, so a food tried once or twice stays near the usual
  # until more meals back it up.
  FAVORITE_HALF_LIFE_DAYS = 90
  FAVORITE_PRIOR_MEALS = 3
  # A food is a favorite when it scores at least this much above the usual, or
  # when it is the only food of its type in the list (then it is the usual).
  FAVORITE_MARGIN = 1.0

  # The photo: an image a browser or phone produces, small enough to show in the list.
  AVATAR_CONTENT_TYPES = %w[image/jpeg image/png image/gif image/webp image/heic image/heif image/avif].freeze
  AVATAR_MAX_SIZE = 10.megabytes

  # Chosen on the pet form. The monthly kibble price check uses it to leave out the
  # other species' food, and the pages use it to say "cat" or "dog" (Pet.kind_of).
  enum :species, { cat: "cat", dog: "dog" }, default: "cat", validate: true
  SPECIES_EMOJI = { "cat" => "🐱", "dog" => "🐶" }.freeze

  # What to call these pets on a page: "cat" or "dog" when they are all one species,
  # "pet" when there are both or none yet.
  def self.kind_of(pets)
    species = if pets.is_a?(ActiveRecord::Relation)
      pets.unscope(:order, :limit, :offset, :select).distinct.pluck(:species)
    else
      pets.map(&:species).uniq
    end
    species.one? ? species.first : "pet"
  end

  # The words for a sentence about pets of that kind (Pet.kind_of), in the current
  # language: { pet: "dog", pets: "dogs", Pet: "Dog" }, for %{pet}, %{pets} and %{Pet}.
  def self.words(kind)
    one = I18n.t("pets.words.#{kind}.one")
    { pet: one, pets: I18n.t("pets.words.#{kind}.other"), Pet: one.capitalize }
  end

  has_one_attached :pet_avatar
  # A cat belongs to a household; who manages it is the household's owner.
  belongs_to :household
  # The owner of the pet's household: the one person who manages it.
  delegate :owner, to: :household, allow_nil: true
  delegate :timezone, to: :owner, allow_nil: true
  # A litter box's records belong to the household: they stay, without the cat.
  before_destroy -> { care_events.litter.update_all(pet_id: nil) }, prepend: true
  has_many :care_events, dependent: :delete_all
  has_many :medications, dependent: :delete_all
  has_many :trackers, dependent: :destroy
  has_many :health_checks, dependent: :destroy
  has_many :vet_visits, dependent: :destroy
  has_many :kibble_price_checks, dependent: :destroy
  # How often the owner is reminded to weigh it (WeighingSchedule); any other number of days is "Custom".
  WEIGH_PRESETS = { "weekly" => 7, "two_weeks" => 14, "monthly" => 30 }.freeze
  WEIGH_DAYS = 1..365
  validates :weigh_every_days, numericality: { only_integer: true, in: WEIGH_DAYS }
  validates :petname, presence: true,
                      length: { minimum: 2, maximum: 25 }
  # Only a newly chosen photo is checked, so cats with an older photo can still be edited.
  validate :pet_avatar_is_a_small_image, if: -> { attachment_changes["pet_avatar"].present? && pet_avatar.attached? }

  # The cat's feeding records as CSV, oldest first on the given clock. Sorted in Ruby
  # because feed_time is stored in UTC and wraps past midnight.
  def trackers_csv(timezone)
    sorted = trackers.to_a.sort_by { |t| [ t.date, t.feed_time&.in_time_zone(timezone)&.strftime("%H:%M") || "00:00" ] }
    Tracker.to_csv(sorted, timezone)
  end

  # A backup file name that is safe on any system and unique per cat, even when two
  # cats share a name; dated when given a date.
  def backup_filename(date = nil)
    safe_petname = petname.gsub(/[\/\\?%*:|"<>]/, "_")
    "#{safe_petname}_trackers_petid_#{id}#{"_#{date.strftime('%Y%m%d')}" if date}.csv"
  end

  # Pets in households the user owns or is a member of (caregiver or viewer).
  scope :accessible_by, ->(user) {
    where(household_id: Household.where(owner_id: user.id).select(:id))
      .or(where(household_id: HouseholdMembership.where(user_id: user.id).select(:household_id)))
  }
  # Pets in the household the user owns.
  scope :owned_by, ->(user) { where(household_id: Household.where(owner_id: user.id).select(:id)) }

  # New pets are not shared until the owner turns on a share link.
  scope :shared, -> { where.not(share_token: nil).where("share_expires_at IS NULL OR share_expires_at > ?", Time.current) }

  def self.find_shared!(token)
    shared.find_by!(share_token: token.to_s)
  end

  def sharing?
    share_token.present? && !share_expired?
  end

  def share_expired?
    share_expires_at.present? && share_expires_at <= Time.current
  end

  # Creates a new link, so any earlier link stops working.
  def share!(expires_in: nil)
    update_columns(share_token: SecureRandom.urlsafe_base64(24), share_expires_at: expires_in&.from_now, updated_at: Time.current)
  end

  def stop_sharing!
    update_columns(share_token: nil, share_expires_at: nil, updated_at: Time.current)
  end

  # Rated foods grouped by type, brand and description, best food score first.
  # Each has its five best-scored days (latest first) and how its score
  # compares with the pet's usual score for that food type. Meals at a cat
  # hotel are left out. food_type is a partial, case-insensitive match.
  def favorite_foods(food_type: nil)
    trackers = favorite_meals
    trackers = trackers.where(Tracker.arel_table[:food_type].matches("%#{food_type.strip}%")) if food_type.present?

    rank_favorites(trackers, usual: usual_scores(favorite_meals))
  end

  # The kibbles this pet has loved lately, most loved first, each with the
  # dry-food bag it was last fed from (nil when none was recorded). A kibble
  # needs a score at least margin above the pet's usual kibble score, unless
  # it is the only kibble fed since then.
  def favorite_kibbles(margin: FAVORITE_MARGIN, since: FAVORITE_KIBBLE_WINDOW.ago, limit: 5)
    trackers = favorite_meals.kibble.where(date: since.to_date..).includes(:dry_food)

    rank_favorites(trackers, usual: usual_scores(favorite_meals.kibble), margin: margin) { |group| { dry_food: group.find(&:dry_food)&.dry_food } }
      .select { |food| food[:favorite] }
      .first(limit)
  end

  private

  # The type is the one Active Storage read from the file itself, not the one the browser claimed.
  def pet_avatar_is_a_small_image
    errors.add(:pet_avatar, :not_an_image) unless AVATAR_CONTENT_TYPES.include?(pet_avatar.blob.content_type)
    errors.add(:pet_avatar, :too_large, megabytes: AVATAR_MAX_SIZE / 1.megabyte) if pet_avatar.blob.byte_size > AVATAR_MAX_SIZE
  end

  # Rated feedings away from a cat hotel, latest first: other people rate the
  # meals there, somewhere else.
  def favorite_meals
    trackers.rated.not_at_hotel.order(date: :desc)
  end

  # The pet's average meal score per food type, e.g. { "kibble" => 17.1 }.
  def usual_scores(meals)
    meals.reorder(nil).group(:food_type).average(:favorite_score).to_h { |type, score| [ type.to_s, score.to_f ] }
  end

  # Newer meals count more, measured back from the pet's latest rated meal, so
  # a pause in record keeping does not wipe out its favorites.
  def rank_favorites(trackers, usual:, margin: FAVORITE_MARGIN)
    trackers = trackers.to_a
    latest = favorite_meals.maximum(:date)

    foods = group_favorites(trackers).map do |key, group|
      summary = favorite_summary(key, group, usual: usual.fetch(group.first.food_type.to_s, 0.0), latest: latest)
      block_given? ? summary.merge(yield(group)) : summary
    end
    foods_per_type = foods.map { |food| food[:food_type] }.tally
    foods.each do |food|
      food[:only_of_type] = foods_per_type[food[:food_type]] == 1
      food[:favorite] = food[:vs_usual] >= margin || food[:only_of_type]
    end.sort_by { |food| [ -food[:score], -food[:count] ] }
  end

  # A trailing count such as "x3" or "（x3）" does not make a different food.
  def group_favorites(trackers)
    trackers.group_by do |tracker|
      clean_description = tracker.description.to_s.gsub("（", "(").gsub("）", ")").gsub(/\s*[\(\s]*[xX×]\s*\d+[\)\s]*\z/, "").squish.downcase

      [ tracker.food_type.to_s.squish.downcase, tracker.brand.to_s.squish.downcase, clean_description ]
    end
  end

  def favorite_summary((food_type, brand, description), group_trackers, usual:, latest:)
    unique_daily_results = group_trackers.sort_by { |t| t.favorite_score }.reverse
                                         .uniq { |t| t.date }
    score = food_score(group_trackers, usual: usual, latest: latest).round(1)
    vs_usual = (score - usual).round(1)
    {
      food_type: food_type,
      brand: brand,
      description: description,
      count: group_trackers.size,
      score: score,
      usual: usual.round(1),
      vs_usual: vs_usual,
      first_date: group_trackers.map(&:date).min.strftime("%Y/%m/%d"),
      last_date: group_trackers.map(&:date).max.strftime("%Y/%m/%d"),
      results: unique_daily_results.first(5).sort_by { |t| t.date }.reverse.map do |t|
        {
          id: t.id,
          date: t.date.strftime("%Y/%m/%d"),
          result: t.result,
          favorite_score: t.favorite_score
        }
      end
    }
  end

  def food_score(meals, usual:, latest:)
    weights = meals.map { |meal| 0.5**((latest - meal.date).to_i / FAVORITE_HALF_LIFE_DAYS.to_f) }
    weighted = meals.zip(weights).sum { |meal, weight| meal.favorite_score.to_i * weight }

    (weighted + FAVORITE_PRIOR_MEALS * usual) / (weights.sum + FAVORITE_PRIOR_MEALS)
  end
end
