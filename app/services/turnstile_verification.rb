# frozen_string_literal: true

require "json"
require "net/http"

class TurnstileVerification
  VERIFY_URL = URI("https://challenges.cloudflare.com/turnstile/v0/siteverify")

  Result = Struct.new(:success?, :error_codes, keyword_init: true)

  class << self
    def enabled?
      site_key.present? && secret_key.present?
    end

    def site_key
      ENV["TURNSTILE_SITE_KEY"].to_s
    end

    def call(token:, remote_ip:)
      return Result.new(success?: true, error_codes: []) unless enabled?
      return Result.new(success?: false, error_codes: [ "missing-input-response" ]) if token.blank?

      res = Net::HTTP.post_form(
        VERIFY_URL,
        {
          "secret" => secret_key,
          "response" => token,
          "remoteip" => remote_ip.to_s
        }
      )
      body = JSON.parse(res.body)

      Result.new(
        success?: body["success"] == true,
        error_codes: Array(body["error-codes"])
      )
    rescue JSON::ParserError, IOError, SystemCallError, Timeout::Error => e
      Rails.logger.warn("[Turnstile] verification unavailable: #{e.class}: #{e.message}")
      Result.new(success?: false, error_codes: [ "verification-unavailable" ])
    end

    private

    def secret_key
      ENV["TURNSTILE_SECRET_KEY"].to_s
    end
  end
end
