# The in-app guide (/doc): 15 topics in 4 groups, each on its own page (/doc/<id>).
# The newer topics come from doc_page.feature_sections in the locale files; the first
# five are built from their own doc_page keys. Wording lives in the locales only.
class Guide
  GROUPS = {
    get_started: %w[user_account pet_manage dry_food trackers],
    every_day: %w[today medications reminders households],
    progress: %w[favorite_food kibble_prices health_checks vet_visits],
    data_apps: %w[import sharing mobile]
  }.freeze
  IDS = GROUPS.values.flatten.freeze
  EMOJI = {
    "user_account" => "👤", "pet_manage" => "🐾", "dry_food" => "🥣", "trackers" => "🍽️", "today" => "☀️",
    "medications" => "💊", "reminders" => "⏰", "households" => "🏠", "favorite_food" => "⭐", "kibble_prices" => "🏷️",
    "health_checks" => "🩺", "vet_visits" => "🩹", "import" => "📄", "sharing" => "🔗", "mobile" => "📱"
  }.freeze
  IMAGES = { "user_account" => "user_account.png", "pet_manage" => "pet_management.png",
             "dry_food" => "dry_food.png", "trackers" => "trackers.png" }.freeze

  # A step list. items are strings, or { text:, sub: [strings], hint: } for a step with choices.
  Part = Data.define(:title, :ordered, :items, :intro, :note)
  Topic = Data.define(:id, :title, :description, :parts) do
    def emoji = EMOJI.fetch(id)
    def image = IMAGES[id]
    def group = GROUPS.find { |_, ids| ids.include?(id) }.first
    def csv_guide? = id == "import"
    def to_param = id
    # Everything the hub's search looks through.
    def search_text
      csv = csv_guide? ? I18n.t("doc_page").values_at(:import_guide_description, :import_format_note, :hungry_option_1, :hungry_option_2, :hungry_option_3) : []
      [ title, description, *csv, *parts.flat_map { |part| [ part.title, part.intro, part.note, *part.items.flat_map { |item| item.is_a?(Hash) ? [ item[:text], *item[:sub], item[:hint] ] : item } ] } ]
        .compact.join(" ").downcase
    end
  end

  # "Sign Up: Navigate to…" → ["Sign Up", "Navigate to…"]; a step with no short lead → [nil, text].
  # A lead ending in a digit is a time ("at 19:50"), and one with an open bracket ("（例：")
  # is mid-sentence: neither is a lead.
  def self.split_lead(text)
    match = text.to_s.match(/\A([^:：]{1,41}?[^\d\s])\s*[:：]\s*(.+)\z/m)
    return [ nil, text ] unless match
    lead = match[1]
    return [ nil, text ] if lead.count("(（「'") > lead.count(")）」'") || lead.count("'").odd?
    [ lead, match[2] ]
  end

  def self.topics = IDS.map { |id| find(id) }

  def self.find(id)
    return unless IDS.include?(id.to_s)
    built_in(id.to_s) || feature(id.to_s)
  end

  def self.neighbours(topic)
    index = IDS.index(topic.id)
    [ (find(IDS[index - 1]) if index.positive?), find(IDS[index + 1]) ]
  end

  def self.feature(id)
    section = I18n.t("doc_page.feature_sections").find { |s| s[:id] == id } or return
    Topic.new(id: id, title: section[:title], description: section[:description],
              parts: section[:groups].map { |g| Part.new(title: g[:title], ordered: g[:ordered], items: g[:items], intro: nil, note: nil) })
  end

  def self.built_in(id)
    t = ->(key, **options) { I18n.t("doc_page.#{key}", **options) }
    steps = ->(prefix, range) { range.map { |i| t.("#{prefix}_step_#{i}") } }
    part = ->(title, items, ordered: true, intro: nil, note: nil) { Part.new(title: title, ordered: ordered, items: items, intro: intro, note: note) }
    case id
    when "user_account"
      Topic.new(id: id, title: t.(:user_account_title), description: t.(:user_account_description), parts: [
        part.(t.(:creating_account_title), [ t.(:creating_account_step_1),
          { text: t.(:creating_account_step_2), sub: %w[a b c].map { |l| t.("creating_account_step_2#{l}") }, hint: t.(:creating_account_step_2d) },
          t.(:creating_account_step_3) ], note: t.(:creating_account_confirm_email)),
        part.(t.(:signing_in_title), steps.("signing_in", 1..3)),
        part.(t.(:third_party_signin_title), [], intro: t.(:third_party_signin_description)),
        part.(t.(:timezone_title), [], intro: t.(:timezone_description))
      ])
    when "pet_manage"
      Topic.new(id: id, title: t.(:pet_management_title), description: t.(:pet_management_description), parts: [
        part.(t.(:adding_pet_title), steps.("adding_pet", 1..4)),
        part.(t.(:viewing_editing_pets_title), steps.("viewing_editing_pets", 1..2), ordered: false, intro: t.(:viewing_editing_pets_description))
      ])
    when "dry_food"
      Topic.new(id: id, title: t.(:dry_food_storage_title), description: t.(:dry_food_storage_description), parts: [
        part.(t.(:adding_dry_food_title), steps.("adding_dry_food", 1..4)),
        part.(t.(:managing_inventory_title), steps.("managing_inventory", 1..4), ordered: false)
      ])
    when "trackers"
      Topic.new(id: id, title: t.(:trackers_title), description: t.(:trackers_description), parts: [
        part.(t.(:creating_tracker_title), steps.("creating_tracker", 1..5), note: t.(:creating_tracker_wet_tip))
      ])
    when "import"
      Topic.new(id: id, title: t.(:importing_trackers_title), description: t.(:importing_trackers_description), parts: [
        part.(t.(:importing_trackers_title), steps.("importing_trackers", 1..4))
      ])
    end
  end
  private_class_method :feature, :built_in
end
