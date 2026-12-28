# One public page opened by someone not signed in, once per visitor, day and page, for
# the admin's Stats page (AppStats). The page itself reports it (visit_controller.js),
# so a bot that only fetches the page isn't counted, and BOT leaves out ones that say so.
# The IP address isn't kept: with the browser's name and a random salt it makes
# visitor_hash, and the salt is replaced every day, so nobody can be followed from one
# day to the next.
class PageVisit < ApplicationRecord
  PAGES = %w[home about guide privacy terms sign_in sign_up invitation].freeze
  BOT = /bot|crawl|spider|slurp|preview|headless|lighthouse|pingdom|uptime|monitor/i
  SALT_KEY = "page_visit_salt".freeze
  # A site's names count as one: lnkd.in, www.linkedin.com and ?utm_source=linkedin.
  SOURCES = {
    "linkedin" => %w[linkedin lnkd], "line" => %w[line], "facebook" => %w[facebook fb], "instagram" => %w[instagram],
    "threads" => %w[threads], "x" => %w[t.co x twitter], "google" => %w[google], "bing" => %w[bing], "yahoo" => %w[yahoo],
    "duckduckgo" => %w[duckduckgo], "youtube" => %w[youtube youtu], "github" => %w[github]
  }.freeze

  validates :page, inclusion: { in: PAGES }

  class << self
    def record(page:, ip:, user_agent:, own_host:, utm: nil, referrer: nil, time_zone: nil)
      return if PAGES.exclude?(page) || user_agent.blank? || user_agent.match?(BOT)

      today = AppStats.today
      insert({ visited_on: today, page: page, visitor_hash: visitor_hash(today, ip, user_agent), created_at: Time.current,
               source: source_of(utm, referrer, own_host), country_code: Country.for_time_zone(time_zone)&.code },
             unique_by: %i[visited_on visitor_hash page])
    end

    # Where the visitor came from: ?utm_source= first, then the other site's name; nil
    # when neither is known.
    def source_of(utm, referrer, own_host)
      name = utm.to_s.downcase.gsub(/[^a-z0-9._-]/, "").first(40).presence
      name ||= referrer.to_s.downcase[/\A[a-z0-9.-]{1,100}\z/]&.delete_prefix("www.")
      return if name.blank? || name == own_host.to_s.downcase.delete_prefix("www.")

      parts = name.split(".")
      SOURCES.find { |_, words| words.include?(name) || parts.intersect?(words - [ "x" ]) || (words.include?("x") && name == "x.com") }&.first || name
    end

    private

    def visitor_hash(day, ip, user_agent)
      OpenSSL::HMAC.hexdigest("SHA256", salt(day), "#{ip}|#{user_agent}").first(16)
    end

    # One salt at a time: a new day's takes the old one's place.
    def salt(day)
      saved_day, saved = Rails.cache.read(SALT_KEY)
      return saved if saved_day == day.iso8601

      SecureRandom.hex(32).tap { |fresh| Rails.cache.write(SALT_KEY, [ day.iso8601, fresh ]) }
    end
  end
end
