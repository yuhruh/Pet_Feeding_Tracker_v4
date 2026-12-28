# The numbers on the admin's Stats page (StatsController), counted from the app's own
# records and PageVisit. Totals only: no names, emails or cats. The demo account and its
# household are left out. Days are Asia/Taipei days, whatever clock the admin is on.
#
# "Active" means a record was saved. Only owners can save meals, reports, vet visits and
# food bags, so those count for the owner; a care record counts for whoever tapped it.
class AppStats
  ZONE = "Asia/Taipei".freeze
  PERIODS = %w[4w 12w 6m ytd all].freeze
  DEFAULT_PERIOD = "12w".freeze
  FEATURES = %i[meals fed weight litter water meds health_reports vet_visits food_bags].freeze
  TILES = %i[active_households active_people new_people meals].freeze

  # Something saved by a person in a household.
  Activity = Data.define(:at, :household_id, :user_id, :feature)
  Tile = Data.define(:value, :previous) do
    def change = value - previous
  end

  attr_reader :period, :now

  def self.today = Time.current.in_time_zone(ZONE).to_date

  def initialize(period = nil, now: Time.current)
    @period = PERIODS.include?(period) ? period : DEFAULT_PERIOD
    @now = now.in_time_zone(ZONE)
  end

  def today = now.to_date

  # The bars: a day each for 4 weeks, 7 days each for 12 weeks (the last ends today), else a month each.
  def unit = { "4w" => :day, "12w" => :week }.fetch(period, :month)

  def buckets
    @buckets ||=
      case unit
      when :day then ((today - 27)..today).map { |day| day..day }
      when :week then 11.downto(0).map { |weeks| (today - (weeks * 7) - 6)..(today - (weeks * 7)) }
      else months.map { |month| month..[ month.end_of_month, today ].min }
      end
  end

  def range = buckets.first.first..buckets.last.last

  def total_people = people.count
  def total_households = households.count
  def total_pets = Pet.where(household_id: households.select(:id)).count

  # The last 7 days up to now, beside the same stretch a week earlier, so a day that
  # isn't over yet doesn't look like a drop.
  def tiles
    @tiles ||= TILES.index_with { |key| Tile.new(value: tile_value(key, last_week), previous: tile_value(key, week_before)) }
  end

  def active_households = per_bucket(activities, :household_id)
  def new_people = tally_by_bucket(sign_ups)

  # [feature, households that used it, times used], the most used first.
  def features
    used = activities.select { |activity| range.cover?(day(activity.at)) }.group_by(&:feature)
    rows = FEATURES.map { |feature| [ feature, used.fetch(feature, []).uniq(&:household_id).size, used.fetch(feature, []).size ] }
    rows.sort_by.with_index { |(_, households, times), index| [ -households, -times, index ] }
  end

  # The first day visits were counted; nil before there is one.
  def counting_since = @counting_since ||= PageVisit.minimum(:visited_on)

  # A visitor counts once a day.
  def visitors = visits_by_visitor.size

  def visitors_by_bucket
    counts = visits_by_visitor.keys.map(&:first).tally
    buckets.map { |days| counts.sum { |date, count| days.cover?(date) ? count : 0 } }
  end

  # Visitors, the ones who opened Sign up or an invitation, and the new accounts since counting began.
  def funnel
    opened = visits_by_visitor.values.count { |visits| visits.any? { |visit| %w[sign_up invitation].include?(visit.page) } }
    joined = counting_since ? sign_ups.count { |at| day(at) >= counting_since && range.cover?(day(at)) } : 0
    { visitors: visitors, opened_sign_up: opened, new_people: joined }
  end

  # [source or nil, visitors]: the first place that day's visits name.
  def sources = sorted_tally(visits_by_visitor.values.map { |visits| visits.filter_map(&:source).first })

  def pages = sorted_tally(visits.map(&:page))

  # [Country or nil, people (everyone so far), visitors (in the period)]
  def countries
    from_people = people.pluck(:timezone).map { |zone| Country.for_time_zone(zone)&.code }.tally
    from_visits = visits_by_visitor.values.map { |visits| visits.filter_map(&:country_code).first }.tally
    rows = (from_people.keys | from_visits.keys).map { |code| [ code && Country.new(code), from_people.fetch(code, 0), from_visits.fetch(code, 0) ] }
    rows.sort_by { |country, people, visitors| [ country ? 0 : 1, -people, -visitors, country&.code.to_s ] }
  end

  private

  def day(time) = time.in_time_zone(ZONE).to_date

  def people = User.where.not(email_address: User::DEMO_EMAIL)
  def households = Household.where(owner_id: people.select(:id))

  def months
    first = { "6m" => today.beginning_of_month << 5, "ytd" => today.beginning_of_year }.fetch(period) do
      (people.minimum(:created_at)&.then { |time| day(time) } || today).beginning_of_month
    end
    first.step(today).select { |date| date.day == 1 }
  end

  def last_week = (now.beginning_of_day - 6.days)..now
  def week_before = (now.beginning_of_day - 13.days)..(now - 7.days)

  # Everything the page needs in one go: the bars' days, and the tiles' two weeks.
  def window = [ range.first.in_time_zone(ZONE), week_before.first ].min..now

  def tile_value(key, times)
    return sign_ups.count { |at| times.cover?(at) } if key == :new_people

    found = activities.select { |activity| times.cover?(activity.at) }
    case key
    when :active_households then found.uniq(&:household_id).size
    when :active_people then found.filter_map(&:user_id).uniq.size
    when :meals then found.count { |activity| activity.feature == :meals }
    end
  end

  def sign_ups = @sign_ups ||= people.where(created_at: window).pluck(:created_at)

  def activities
    @activities ||= begin
      owned = "households.id", "households.owner_id"
      by_pet = { meals: Tracker, health_reports: HealthCheck, vet_visits: VetVisit }.flat_map do |feature, model|
        model.joins(pet: :household).merge(households).where(created_at: window)
             .pluck("#{model.table_name}.created_at", *owned).map { |row| Activity.new(*row, feature) }
      end
      bags = DryFood.joins(:household).merge(households).where(created_at: window).pluck("dry_foods.created_at", *owned)
                    .map { |row| Activity.new(*row, :food_bags) }
      care = CareEvent.kept.joins(:household).merge(households).where(created_at: window)
                      .pluck("care_events.created_at", "care_events.household_id", "care_events.actor_id", "care_events.kind")
                      .map { |at, household, actor, kind| Activity.new(at, household, actor, kind.to_sym) }
      by_pet + bags + care
    end
  end

  # How many different households (or people) in each bar.
  def per_bucket(rows, key)
    seen = rows.map { |row| [ day(row.at), row.public_send(key) ] }.uniq
    buckets.map { |days| seen.filter_map { |date, id| id if days.cover?(date) }.uniq.size }
  end

  def tally_by_bucket(times)
    dates = times.map { |time| day(time) }
    buckets.map { |days| dates.count { |date| days.cover?(date) } }
  end

  def visits = @visits ||= PageVisit.where(visited_on: range).order(:created_at).to_a
  def visits_by_visitor = @visits_by_visitor ||= visits.group_by { |visit| [ visit.visited_on, visit.visitor_hash ] }
  def sorted_tally(values) = values.tally.sort_by { |value, count| [ -count, value.to_s ] }
end
