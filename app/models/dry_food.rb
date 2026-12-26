class DryFood < ApplicationRecord
  # A bag added, restocked, archived or deleted refreshes the household's open pages.
  include RefreshesHouseholdPages

  # A food bag belongs to a household, shared by its cats.
  belongs_to :household
  has_many :trackers, dependent: :nullify

  enum :food_type, { kibble: "Kibble", freeze_dried: "Freeze-Dried" }

  # Food bags in the household the user owns.
  scope :owned_by, ->(user) { where(household_id: Household.where(owner_id: user.id).select(:id)) }
  # A finished bag can be archived instead of deleted: it keeps its name and its
  # feedings, leaves the storage cards and the meal form, and can be bought again.
  scope :in_storage, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  validates :carried_over_amount, numericality: { greater_than_or_equal_to: 0 }
  # A new bag needs all four; older bags saved without them still restock and update.
  validates :food_type, :brand, :description, presence: true, on: :create
  validates :amount, numericality: { greater_than: 0, less_than_or_equal_to: 15_000 }, on: :create
  validates :amount, numericality: { greater_than: 0, less_than_or_equal_to: 15_000 }, on: :restock

  before_create :set_left_amount

  def archived? = archived_at.present?

  def archive! = update_columns(archived_at: Time.current).tap { refresh_household_pages }

  def unarchive! = update_columns(archived_at: nil).tap { refresh_household_pages }

  def brand_with_description
    "#{brand} - #{description}"
  end

  # Leftovers stay in the bowl and the next feeding only tops the bowl up, so a
  # feeding takes from the bag its amount less what the cat's previous feeding
  # left, unless that leftover was never recorded or was thrown away. A restock
  # archives the bag's feedings but not the bowl: the first feeding after it
  # still tops up the last one's leftover. Only feedings since the restock count,
  # against the new bag plus what was kept from the old one.
  def update_used_amount!
    with_lock do
      offset = Tracker.feed_time_offset(household.owner&.timezone)
      drawn = {}
      Tracker.where(dry_food_id: id).group_by(&:pet_id).each_value do |pet_feedings|
        bowl = 0
        pet_feedings.sort_by { |t| feeding_order(t, offset) }.each do |t|
          drawn[t] = [ t.amount.to_d - bowl, 0 ].max unless t.archived_dry_food
          bowl = t.left_amount.nil? || t.leftover_discarded? ? 0 : t.left_amount
        end
      end
      total_poured = drawn.values.sum

      Rails.logger.info "[DryFood Inventory] Bag ID: #{id} | Total Trackers: #{drawn.size}"
      Rails.logger.info "[DryFood Inventory] Drawn Amounts: #{drawn.values}"
      Rails.logger.info "[DryFood Inventory] Calculated Sum: #{total_poured}"

      daily_sums = drawn.group_by { |t, _| t.date }.values.map { |day| day.sum { |_, grams| grams } }
      avg_daily = daily_sums.any? ? (daily_sums.sum.to_f / daily_sums.size).round(2) : 0
      remaining = [ amount + carried_over_amount - total_poured, 0 ].max
      days_left = avg_daily > 0 ? (remaining / avg_daily).to_i : 0
      end_date = avg_daily > 0 ? Date.current + days_left.days : nil

      update_columns(
        total_ate_amount: total_poured,
        left_amount: remaining,
        average_used_amount: avg_daily,
        days_remaining: end_date
      )
    end
  end

  # This cat's latest feeding out of this bag, from before a restock too. Its
  # leftover is still in the bowl, so the next feeding only tops it up and takes
  # its amount less that leftover from the bag, unless the leftover was thrown away.
  def newest_feeding_for(pet)
    offset = Tracker.feed_time_offset(household.owner&.timezone)
    Tracker.where(dry_food_id: id, pet_id: pet.id).max_by { |t| feeding_order(t, offset) }
  end

  # Restocks with a new bag of `new_amount` grams, keeping `kept_amount` grams
  # still in the old one. Past feedings stay on record but no longer count.
  # An archived bag bought again comes back into storage.
  def restock(new_amount, kept_amount)
    self.amount = new_amount
    self.carried_over_amount = kept_amount.presence || 0
    return false unless valid?(:restock)

    transaction do
      save!(context: :restock)
      trackers.update_all(archived_dry_food: true)
      update_columns(left_amount: amount + carried_over_amount, total_ate_amount: 0, average_used_amount: 0, days_remaining: nil, archived_at: nil)
    end
    true
  end

  private

  # Date, then time of day on the owner's clock (feed_time is stored in UTC), then id.
  def feeding_order(tracker, offset)
    seconds = tracker.feed_time ? (tracker.feed_time.utc.seconds_since_midnight + offset) % 1.day : 0
    [ tracker.date || Date.new(0), seconds, tracker.id ]
  end

  def set_left_amount
    self.left_amount = amount
  end
end
