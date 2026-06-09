# frozen_string_literal: true

require "digest"

class LlmUsageLimiter
  class LimitExceeded < StandardError; end

  DEFAULT_SESSION_DAILY_LIMIT = 20
  DEFAULT_IP_DAILY_LIMIT = 40
  DEFAULT_APP_DAILY_LIMIT = 120

  class << self
    def consume!(provider:, usage_key: Current.llm_usage_key, ip: Current.llm_ip, amount: 1)
      return unless provider.to_sym == :openai

      today = Time.zone.today.iso8601
      ttl = seconds_until_tomorrow

      app_limit = int_env("OPENAI_APP_DAILY_REQUEST_LIMIT", DEFAULT_APP_DAILY_LIMIT)
      enforce!("llm:openai:app:#{today}", app_limit, amount, ttl, "quota OpenAI journalier atteint")

      ip_limit = int_env("OPENAI_IP_DAILY_REQUEST_LIMIT", DEFAULT_IP_DAILY_LIMIT)
      enforce!("llm:openai:ip:#{today}:#{hash_key(ip)}", ip_limit, amount, ttl, "quota OpenAI de cette adresse atteint pour aujourd'hui") if ip.present?

      session_limit = int_env("OPENAI_SESSION_DAILY_REQUEST_LIMIT", DEFAULT_SESSION_DAILY_LIMIT)
      return if usage_key.blank?

      enforce!(
        "llm:openai:session:#{today}:#{usage_key}",
        session_limit,
        amount,
        ttl,
        "quota OpenAI de cette session atteint pour aujourd'hui"
      )
    end

    private

    def enforce!(key, limit, amount, ttl, message)
      return if limit <= 0

      current = Rails.cache.read(key).to_i
      raise LimitExceeded, "#{message} (#{current}/#{limit})." if current + amount > limit

      count = increment(key, amount, ttl)
      raise LimitExceeded, "#{message} (#{count}/#{limit})." if count > limit
    end

    def increment(key, amount, ttl)
      Rails.cache.write(key, 0, expires_in: ttl, unless_exist: true)
      Rails.cache.increment(key, amount, expires_in: ttl) || fallback_increment(key, amount, ttl)
    end

    def fallback_increment(key, amount, ttl)
      count = Rails.cache.read(key).to_i + amount
      Rails.cache.write(key, count, expires_in: ttl)
      count
    end

    def int_env(name, fallback)
      Integer(ENV.fetch(name, fallback).to_s)
    rescue ArgumentError, TypeError
      fallback
    end

    def hash_key(value)
      Digest::SHA256.hexdigest(value.to_s)[0, 24]
    end

    def seconds_until_tomorrow
      (Time.zone.tomorrow.beginning_of_day - Time.zone.now).to_i
    end
  end
end
