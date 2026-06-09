# frozen_string_literal: true

require "securerandom"

class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  before_action :set_llm_usage_key

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def set_llm_usage_key
    session[:llm_usage_key] ||= SecureRandom.uuid
    Current.llm_usage_key = session[:llm_usage_key]
    Current.llm_ip = request.remote_ip
  end
end
