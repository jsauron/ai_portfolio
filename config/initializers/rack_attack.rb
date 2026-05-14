# frozen_string_literal: true

Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

class Rack::Attack
  LLM_PATHS = %w[
    /assistant/chat
    /framing/analyze
    /framing/benchmark_reco
    /urban-assist/messages
  ].to_set.freeze

  throttle("llm_endpoints/ip", limit: 25, period: 60) do |req|
    req.ip if req.post? && LLM_PATHS.include?(req.path)
  end

  self.throttled_responder = lambda do |env|
    match_data = env["rack.attack.match_data"] || {}
    retry_after = (match_data[:period] || 60) - (match_data[:epoch_time] % (match_data[:period] || 60))

    headers = {
      "Content-Type" => "application/json; charset=utf-8",
      "Retry-After" => retry_after.to_s
    }

    body = {
      error: "Trop de requêtes. Merci de patienter une minute avant de réessayer.",
      retry_after: retry_after
    }.to_json

    [ 429, headers, [ body ] ]
  end
end
