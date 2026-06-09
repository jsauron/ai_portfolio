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

  def verify_turnstile_json!
    return true unless TurnstileVerification.enabled?

    result = TurnstileVerification.call(
      token: turnstile_response_token,
      remote_ip: request.remote_ip
    )
    return true if result.success?

    Rails.logger.warn("[Turnstile] rejected JSON request: #{result.error_codes.join(', ')}")
    render json: {
      error: "turnstile_required",
      reply: "Valide la vérification anti-abus avant d'utiliser l'IA."
    }, status: :forbidden
    false
  end

  def verify_turnstile_redirect!(fallback:)
    return true unless TurnstileVerification.enabled?

    result = TurnstileVerification.call(
      token: turnstile_response_token,
      remote_ip: request.remote_ip
    )
    return true if result.success?

    Rails.logger.warn("[Turnstile] rejected form request: #{result.error_codes.join(', ')}")
    redirect_to fallback, alert: "Valide la vérification anti-abus avant d'utiliser l'IA."
    false
  end

  def turnstile_response_token
    params[:turnstile_token].presence || params[:"cf-turnstile-response"].presence
  end
end
