RubyLLM.configure do |config|
  config.openai_api_key = ENV["OPENAI_API_KEY"]

  key = ENV["OPENAI_API_KEY"].to_s
  base = ENV["OPENAI_API_BASE"].presence

  if base
    config.openai_api_base = base
  elsif key.start_with?("github_pat_")
    # GitHub Models (PAT) — pas l’API OpenAI directe
    config.openai_api_base = "https://models.github.ai/inference"
  else
    config.openai_api_base = "https://api.openai.com/v1"
  end
end
