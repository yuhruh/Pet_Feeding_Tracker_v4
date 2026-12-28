# How the whole app is used (AppStats), for the people in ADMIN_EMAILS (User#admin?).
# Anyone else, signed in or not, gets the 404 page, as if there were no such page.
class StatsController < ApplicationController
  TABS = %w[overview features visitors countries].freeze

  allow_unauthenticated_access
  before_action :admins_only

  def show
    @tab = TABS.include?(params[:tab]) ? params[:tab] : TABS.first
    @stats = AppStats.new(params[:period])
  end

  private

  def admins_only
    return if authenticated? && Current.user.admin?

    render file: Rails.public_path.join("404.html"), status: :not_found, layout: false, content_type: "text/html"
  end
end
