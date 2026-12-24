# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

# Client HTTP unique pour les APIs OpenAI-compatible utilisées par le portfolio
# (OpenAI direct ou GitHub Models).
class GithubModelsClient
  GITHUB_MODELS_BASE_URL = "https://models.github.ai/inference"
  OPENAI_BASE_URL = "https://api.openai.com/v1"

  class ApiError < StandardError; end
  class RateLimitError < ApiError; end
  class JsonParseError < StandardError; end

  CHAT_PATH = "/chat/completions"
  EMBEDDINGS_PATH = "/embeddings"

  JSON_SYSTEM_PROMPT = "Respond ONLY with valid JSON. No markdown, no backticks, no preamble."

  class << self
    def configured?
      token_from_env.present?
    end

    def token_from_env
      openai_key = ENV["OPENAI_API_KEY"].to_s.strip
      return openai_key if openai_key.present?

      github_token = ENV["GITHUB_TOKEN"].to_s.strip
      return github_token if github_token.present?

      nil
    end

    def provider_from_env
      openai_key = ENV["OPENAI_API_KEY"].to_s.strip
      return :github_models if openai_key.start_with?("github_pat_")
      return :openai if openai_key.present?

      return :github_models if ENV["GITHUB_TOKEN"].to_s.strip.present?

      nil
    end

    def chat(messages:, model: nil, max_tokens: 1000, temperature: 0.3)
      new.chat(messages: messages, model: model, max_tokens: max_tokens, temperature: temperature)
    end

    def chat_json(messages:, model: nil, max_tokens: 2000, temperature: 0.2)
      new.chat_json(messages: messages, model: model, max_tokens: max_tokens, temperature: temperature)
    end

    def embed(input:, model: nil)
      new.embed(input: input, model: model)
    end

    def embed_batch(inputs:, batch_size: 20)
      new.embed_batch(inputs: inputs, batch_size: batch_size)
    end
  end

  def initialize(token: self.class.token_from_env, provider: nil)
    @token = token
    @provider = provider || inferred_provider(token)
  end

  def chat(messages:, model: nil, max_tokens: 1000, temperature: 0.3)
    m = normalize_model(model || default_llm_model)
    body = { model: m, messages: messages, max_tokens: max_tokens, temperature: temperature }
    json, elapsed_ms = request_json_with_timing(CHAT_PATH, body)
    log_chat_dev(json, m, elapsed_ms)
    extract_chat_content(json)
  end

  def chat_json(messages:, model: nil, max_tokens: 2000, temperature: 0.2)
    with_json_retry { chat_json_once(messages: messages, model: model, max_tokens: max_tokens, temperature: temperature) }
  end

  def embed(input:, model: nil)
    m = normalize_model(model || default_embedding_model)
    body = { model: m, input: input }
    json, = request_json_with_timing(EMBEDDINGS_PATH, body)
    parse_embedding_response(json, batch: input.is_a?(Array))
  end

  def embed_batch(inputs:, batch_size: 20)
    list = Array(inputs)
    return [] if list.empty?

    list.each_slice(batch_size).each_with_index.flat_map do |slice, index|
      sleep 0.15 if index.positive?
      embed(input: slice)
    end
  end

  private

  def chat_json_once(messages:, model:, max_tokens:, temperature:)
    augmented = [ { role: "system", content: JSON_SYSTEM_PROMPT } ] + Array(messages)
    raw = chat(messages: augmented, model: model, max_tokens: max_tokens, temperature: temperature)
    parse_json_payload(raw)
  end

  def with_json_retry
    yield
  rescue JsonParseError
    yield
  end

  def parse_json_payload(raw)
    cleaned = strip_json_fences(raw.to_s)
    JSON.parse(cleaned)
  rescue JSON::ParserError
    raise JsonParseError, "Invalid JSON after cleanup"
  end

  def strip_json_fences(text)
    t = text.strip
    t = t.sub(/\A```(?:json)?\s*\n?/i, "")
    t.sub(/\n?```\s*\z/, "").strip
  end

  def request_json_with_timing(path, body)
    raise ApiError, "OPENAI_API_KEY ou GITHUB_TOKEN manquant" if @token.blank?

    LlmUsageLimiter.consume!(provider: @provider)

    rate_rounds = 0
    net_failures = 0
    max_rate_rounds = 3
    max_net_failures = 3
    backoff_delays = [ 1, 3 ]

    loop do
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      response =
        begin
          perform_post(path, body)
        rescue Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNRESET, Errno::EPIPE, SocketError, EOFError => e
          net_failures += 1
          raise ApiError, e.message if net_failures >= max_net_failures

          delay = backoff_delays[[ net_failures - 2, 0 ].max] || 3
          sleep(delay)
          redo
        end

      elapsed_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round

      case response
      when Net::HTTPSuccess
        json = parse_response_body_json(response.body)
        return [ json, elapsed_ms ]
      when Net::HTTPTooManyRequests
        sleep retry_after_seconds(response)
        rate_rounds += 1
        raise RateLimitError, "HTTP 429 après #{max_rate_rounds} tentatives" if rate_rounds >= max_rate_rounds
      else
        snippet = response.body.to_s.byteslice(0, 500)
        raise ApiError, "HTTP #{response.code}: #{snippet}"
      end
    end
  end

  def parse_response_body_json(body)
    JSON.parse(body)
  rescue JSON::ParserError => e
    raise ApiError, "Réponse JSON invalide: #{e.message}"
  end

  def perform_post(path, body)
    uri = URI("#{base_url}#{path}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 30
    http.read_timeout = 90

    req = Net::HTTP::Post.new(uri)
    req["Authorization"] = "Bearer #{@token}"
    req["Content-Type"] = "application/json"
    req.body = body.to_json
    http.request(req)
  end

  def retry_after_seconds(response)
    raw = response["Retry-After"].to_s
    sec = raw.present? ? raw.to_i : 5
    sec = 5 if sec <= 0
    sec
  end

  def extract_chat_content(json)
    choice = json.dig("choices", 0)
    msg = choice&.dig("message", "content")
    return msg if msg.present?

    legacy = choice&.dig("text")
    return legacy if legacy.present?

    raise ApiError, "Réponse chat sans contenu texte"
  end

  def parse_embedding_response(json, batch:)
    rows = Array(json["data"]).sort_by { |d| d["index"].to_i }
    vectors = rows.map { |d| d["embedding"] }
    raise ApiError, "Embeddings vides" if vectors.empty?

    batch ? vectors : vectors.first
  end

  def log_chat_dev(json, model, elapsed_ms)
    return unless Rails.env.development?

    usage = json["usage"]
    Rails.logger.debug do
      "[GithubModelsClient] provider=#{@provider} model=#{model} usage=#{usage.inspect} latency_ms=#{elapsed_ms}"
    end
  end

  def default_llm_model
    if github_models?
      ENV.fetch("GITHUB_MODELS_LLM", "openai/gpt-4.1-mini")
    else
      ENV.fetch("OPENAI_MODEL", "gpt-4.1-mini")
    end
  end

  def default_embedding_model
    if github_models?
      ENV.fetch("GITHUB_MODELS_EMBEDDING", "openai/text-embedding-3-small")
    else
      ENV.fetch("OPENAI_EMBEDDING_MODEL", "text-embedding-3-small")
    end
  end

  def base_url
    raw = if github_models?
      ENV["GITHUB_MODELS_INFERENCE_BASE"].presence || GITHUB_MODELS_BASE_URL
    else
      ENV["OPENAI_API_BASE"].presence || OPENAI_BASE_URL
    end

    normalize_base_url(raw)
  end

  def normalize_base_url(url)
    url.to_s.strip.chomp("/")
      .sub(%r{/chat/completions\z}i, "")
      .sub(%r{/embeddings\z}i, "")
  end

  def normalize_model(model)
    model = model.to_s
    return model.delete_prefix("openai/") unless github_models?

    model
  end

  def github_models?
    @provider&.to_sym == :github_models
  end

  def infer_provider_from_token(token)
    token.to_s.start_with?("sk-") ? :openai : :github_models
  end

  def inferred_provider(token)
    return self.class.provider_from_env if token.to_s == self.class.token_from_env.to_s

    infer_provider_from_token(token)
  end
end
