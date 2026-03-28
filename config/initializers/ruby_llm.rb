# frozen_string_literal: true

# Nettoie la clé (guillemets copiés-collés, retours ligne, espaces) — cause fréquente de 401 Unauthorized.
openai_key = ENV.fetch("OPENAI_API_KEY", "").to_s
openai_key = openai_key.strip
openai_key = openai_key.delete_prefix('"').delete_prefix("'").delete_suffix('"').delete_suffix("'")
openai_key = openai_key.gsub(/\s+/, "")

base = ENV["OPENAI_API_BASE"].presence

RubyLLM.configure do |config|
  config.openai_api_key = openai_key

  if base
    config.openai_api_base = base.strip
  elsif openai_key.start_with?("github_pat_")
    # GitHub Models (PAT) — pas l’API OpenAI directe
    config.openai_api_base = "https://models.github.ai/inference"
  else
    config.openai_api_base = "https://api.openai.com/v1"
  end
end

if (Rails.env.development? || Rails.env.test?) && openai_key.blank?
  Rails.logger.warn("[RubyLLM] OPENAI_API_KEY est vide : l’assistant IA renverra une erreur ou le mode secours sans LLM.")
end
