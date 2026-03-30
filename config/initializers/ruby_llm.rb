# frozen_string_literal: true

# Nettoie la clé (guillemets copiés-collés, retours ligne, espaces) — cause fréquente de 401 Unauthorized.
openai_key = ENV.fetch("OPENAI_API_KEY", "").to_s
openai_key = openai_key.strip
openai_key = openai_key.delete_prefix('"').delete_prefix("'").delete_suffix('"').delete_suffix("'")
openai_key = openai_key.gsub(/\s+/, "")

# RubyLLM (provider OpenAI) fait POST sur `#{openai_api_base}/chat/completions` (pas de segment /v1 côté GitHub).
# Doc GitHub Models : https://models.github.ai/inference/chat/completions
# → configurer la base : https://models.github.ai/inference
# Corps JSON (compatible OpenAI) : model (ex. openai/gpt-4o, openai/gpt-4o-mini) + messages [ { role, content }, … ]
# Liste des modèles : https://github.com/marketplace/models
normalize_openai_api_base = lambda do |url|
  u = url.to_s.strip.chomp("/")
  next "" if u.blank?

  # Si l’URL complète est collée par erreur, on ne garde que la base.
  u.sub(%r{/chat/completions\z}i, "")
end

base = normalize_openai_api_base.call(ENV["OPENAI_API_BASE"].presence || ENV["GITHUB_MODELS_INFERENCE_BASE"].presence)

RubyLLM.configure do |config|
  config.openai_api_key = openai_key

  config.openai_api_base = if base.present?
    base
  elsif openai_key.start_with?("github_pat_")
    normalize_openai_api_base.call("https://models.github.ai/inference")
  else
    normalize_openai_api_base.call("https://api.openai.com/v1")
  end
end

if (Rails.env.development? || Rails.env.test?) && openai_key.blank?
  Rails.logger.warn("[RubyLLM] OPENAI_API_KEY est vide : l’assistant IA renverra une erreur ou le mode secours sans LLM.")
end
