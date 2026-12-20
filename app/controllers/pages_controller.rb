class PagesController < ApplicationController
  allow_unauthenticated_access only: [ :hero_section, :about, :doc, :doc_topic, :privacy, :terms ]
  before_action :resume_session, only: [ :hero_section ]

  def hero_section
    redirect_to pets_path if authenticated?
  end

  # The guide's hub: every topic, in its group (Guide).
  def doc
    @topics = Guide.topics
  end

  # One guide topic, with Previous / Next in the hub's order.
  def doc_topic
    @topic = Guide.find(params[:topic]) or raise ActiveRecord::RecordNotFound
    @topics = Guide.topics
    @previous, @next = Guide.neighbours(@topic)
  end

  # Linked from the footer and given to Google as the app's privacy policy and terms.
  def privacy
  end

  def terms
  end
end
