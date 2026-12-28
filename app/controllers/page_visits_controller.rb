# A public page reports that a browser opened it (visit_controller.js). People who are
# signed in, and the Android app, aren't counted.
class PageVisitsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 60, within: 1.minute, with: -> { head :too_many_requests }

  def create
    unless authenticated? || hotwire_native_app?
      PageVisit.record(page: params[:page].to_s, utm: params[:utm], referrer: params[:referrer], time_zone: params[:time_zone],
                       ip: request.remote_ip, user_agent: request.user_agent, own_host: request.host)
    end
    head :no_content
  end
end
