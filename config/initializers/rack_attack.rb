# frozen_string_literal: true

Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

class Rack::Attack
  # Scanners automatiques (backups, .env, etc.) — réponse 404 sans RoutingError Rails.
  BACKUP_PROBE_PATH = %r{
    \.(?:sql(?:\.(?:gz|bz2|zst))?|gz|bz2|zst|zip|tar(?:\.gz)?|bak|old|backup)\z
  }ix.freeze

  blocklist("backup_and_env_probes") do |req|
    path = req.path
    path.match?(BACKUP_PROBE_PATH) ||
      path.start_with?("/.env") ||
      path.include?("/.git")
  end

  self.blocklisted_responder = ->(_env) { [ 404, { "Content-Type" => "text/plain" }, [ "" ] ] }

  LLM_PATHS = %w[
    /assistant/chat
    /framing/analyze
    /framing/benchmark_reco
    /urban-assist/messages
  ].to_set.freeze

  CINEMAP_DATA_PATH = %r{\A/cinemap/movies/\d{4}/data\z}.freeze
  CINEMAP_STATUS_PATH = %r{\A/cinemap/movies/\d{4}/status\z}.freeze

  LLM_ENDPOINTS_IP_MINUTE_LIMIT = Integer(ENV.fetch("LLM_ENDPOINTS_IP_MINUTE_LIMIT", 8))

  throttle("llm_endpoints/ip", limit: LLM_ENDPOINTS_IP_MINUTE_LIMIT, period: 60) do |req|
    req.ip if req.post? && LLM_PATHS.include?(req.path)
  end

  throttle("cinemap_data/ip", limit: 60, period: 60) do |req|
    req.ip if req.get? && req.path.match?(CINEMAP_DATA_PATH)
  end

  throttle("cinemap_status/ip", limit: 30, period: 60) do |req|
    req.ip if req.get? && req.path.match?(CINEMAP_STATUS_PATH)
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
