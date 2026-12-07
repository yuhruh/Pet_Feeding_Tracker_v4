class ApplicationController < ActionController::Base
  include Authentication
  include DemoAccountGuard
  helper SvgHelper
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern, block: -> {
    # Allow the request if it's from our Native app even if the engine version is technically "old"
    return if hotwire_native_app?
    render file: Rails.root.join("public/406-unsupported-browser.html"), layout: false, status: :not_acceptable
  }
  before_action :set_variant
  around_action :switch_locale
  before_action :set_user_time_zone

  def default_url_options
    { locale: I18n.locale }
  end

  private

  # Every JSON error has the same shape: { "error": "message" }, plus "details"
  # (messages by field) when a record failed validation.
  def render_json_error(message, status:, details: nil)
    render json: { error: message, details: details }.compact, status: status
  end

  def render_json_validation_errors(record)
    render_json_error(record.errors.full_messages.to_sentence, status: :unprocessable_entity, details: record.errors.to_hash)
  end

  def set_variant
    request.variant = :native if hotwire_native_app?
  end

  def hotwire_native_app?
    request.user_agent&.include?("Hotwire Native") || request.user_agent&.include?("Turbo Native")
  end
  helper_method :hotwire_native_app?

  # The URL's language for this request only, so it doesn't stay on the thread
  # for whatever runs next (another request, a job, a test).
  def switch_locale(&action)
    I18n.with_locale(params[:locale] || I18n.default_locale, &action)
  end

  def set_user_time_zone
    Time.zone = Current.user.timezone if Current.user&.timezone
  end
end
