# frozen_string_literal: true

# Orchestration complète d'un échange chat avec l'assistant e-commerce.
# Retourne toujours un AssistantChatResult.
#
# Dépendances : ToolRouter, IntentDetector, ResponseFormatter,
#               TextNormalizer, RubyLLM, app/prompts/*.
class AssistantChatService < BaseService
  PROMPTS_DIR = Rails.root.join("app/prompts").freeze

  def initialize(user_input:, session_ctx:)
    @user_input  = user_input.to_s.strip
    @session_ctx = session_ctx.to_s.presence
  end

  def call
    merged = merge_context
    result = run_chat(merged)
    result
  rescue RubyLLM::UnauthorizedError, RubyLLM::ForbiddenError,
         RubyLLM::PaymentRequiredError, RubyLLM::RateLimitError => e
    handle_llm_error(e, merged)
  rescue LlmUsageLimiter::LimitExceeded => e
    handle_llm_limit(e, merged)
  rescue StandardError => e
    handle_standard_error(e, merged)
  end

  private

  attr_reader :user_input, :session_ctx

  # ---------------------------------------------------------------------------
  # Main orchestration
  # ---------------------------------------------------------------------------

  def run_chat(merged)
    if IntentDetector.social_conversation_only?(user_input)
      llm_social_path(merged)
    else
      prefetch_or_route(merged)
    end
  end

  def llm_social_path(merged)
    chat = build_chat(router_system_prompt)
    ai_reply = ask_llm(chat, merged)
    reply = ToolRouter.enhance(
      user_message: user_input, merged_message: merged, ai_reply: ai_reply
    )
    AssistantChatResult.ok(reply: reply, session_ctx: new_session_ctx(merged))
  end

  def prefetch_or_route(merged)
    tool_bundle = ToolRouter.prefetch_tool_bundle(user_input, merged)

    if tool_bundle.nil?
      ai_reply = llm_route(merged)
      tool_bundle = ToolRouter.tool_bundle_from_llm_reply(ai_reply, merged, user_input)
    end

    reply = if tool_bundle
      synthesize(tool_bundle, merged)
    else
      ToolRouter.enhance(
        user_message: user_input, merged_message: merged, ai_reply: ai_reply.to_s
      )
    end

    AssistantChatResult.ok(reply: reply, session_ctx: new_session_ctx(merged))
  end

  def llm_route(merged)
    chat = build_chat(router_system_prompt)
    ask_llm(chat, merged)
  end

  def synthesize(tool_bundle, merged)
    if tool_bundle[:name].to_s.downcase == "catalog_search"
      return ResponseFormatter.catalog_search_reply(user_input, tool_bundle[:body])
    end

    ctx = ResponseFormatter.llm_context_for_prompt(session_catalog_ctx: session_ctx)
    prompt = synthesis_system_prompt(tool_bundle[:name])
    user_msg = synthesis_user_message(merged, tool_bundle[:body], ctx)

    synth_chat = build_chat(prompt)
    text = ResponseFormatter.sanitize_plain_reply(ask_llm(synth_chat, user_msg))
    text.presence || ResponseFormatter.synthesis_fallback(tool_bundle[:name], user_input, tool_bundle[:body])
  end

  # ---------------------------------------------------------------------------
  # Error handling
  # ---------------------------------------------------------------------------

  def handle_llm_error(error, merged)
    log_label = error.is_a?(RubyLLM::RateLimitError) ? "quota / limite" : "auth / facturation"

    tool_bundle = ToolRouter.prefetch_tool_bundle(user_input, merged) rescue nil
    reply = if tool_bundle
      Rails.logger.info("[Assistant] LLM indisponible (#{error.class}, #{log_label}): #{error.message} — données outil sans synthèse.")
      ResponseFormatter.synthesis_fallback(tool_bundle[:name], user_input, tool_bundle[:body])
    else
      ToolRouter.enhance(user_message: user_input, merged_message: merged, ai_reply: "")
    end

    if reply.blank?
      reply = error.is_a?(RubyLLM::RateLimitError) ? llm_rate_limit_hint : llm_auth_failure_hint(error)
      Rails.logger.warn("[Assistant] LLM indisponible (#{error.class}): #{error.message} — aucune réponse de secours.")
    elsif tool_bundle.nil?
      Rails.logger.info("[Assistant] LLM indisponible (#{error.class}, #{log_label}): #{error.message} — réponse sans modèle (social / heuristiques).")
    end

    ctx = reply.present? ? new_session_ctx(merged) : nil
    AssistantChatResult.llm_unavailable(reply: reply, session_ctx: ctx)
  end

  def handle_llm_limit(error, merged)
    Rails.logger.warn("[Assistant] Limite OpenAI locale: #{error.message}")
    AssistantChatResult.rate_limited(
      reply: "Limite d'utilisation IA atteinte pour aujourd'hui. Réessaie demain ou ajuste le quota côté configuration.",
      session_ctx: new_session_ctx(merged)
    )
  end

  def handle_standard_error(error, merged)
    Rails.logger.error("[Assistant] #{error.class}: #{error.message}\n#{error.backtrace&.first(8)&.join("\n")}")

    tool_bundle = ToolRouter.prefetch_tool_bundle(user_input, merged) rescue nil
    if tool_bundle
      reply = ResponseFormatter.synthesis_fallback(tool_bundle[:name], user_input, tool_bundle[:body])
      return AssistantChatResult.llm_unavailable(reply: reply, session_ctx: new_session_ctx(merged))
    end

    msg = if Rails.env.development? || Rails.env.test?
      "Erreur IA : #{error.message}"
    else
      "Une erreur est survenue. Réessaie dans quelques instants."
    end
    AssistantChatResult.error(reply: msg)
  end

  # ---------------------------------------------------------------------------
  # Context merging (extracted from controller)
  # ---------------------------------------------------------------------------

  def merge_context
    r = user_input
    return r if session_ctx.blank?

    return r if short_followup?(r) && IntentDetector.social_conversation_only?(r)
    return r if short_followup?(r) && IntentDetector.topic_switch_message?(r)

    if short_followup?(r) && IntentDetector.price_refinement_message?(r)
      "#{TextNormalizer.strip_budget_phrases(session_ctx)} #{r}".squish
    elsif short_followup?(r)
      "#{session_ctx} #{r}".squish
    else
      r
    end
  end

  def short_followup?(text)
    text.to_s.length < 120
  end

  def new_session_ctx(merged)
    merged.to_s.truncate(400)
  end

  # ---------------------------------------------------------------------------
  # Prompt loading
  # ---------------------------------------------------------------------------

  FALLBACK_SYSTEM_PROMPT = "Tu es un assistant e-commerce de démonstration. Réponds en français, ton cordial et clair. Pas de Markdown."

  def router_system_prompt
    @router_system_prompt ||= File.read(PROMPTS_DIR.join("assistant_router.txt"))
  rescue StandardError => e
    Rails.logger.warn("[Assistant] Impossible de charger le prompt router : #{e.message}")
    FALLBACK_SYSTEM_PROMPT
  end

  def synthesis_system_prompt(tool_name)
    tool_kind = tool_kind_label(tool_name)
    erb = ERB.new(File.read(PROMPTS_DIR.join("assistant_synthesis.txt.erb")))
    erb.result_with_hash(tool_kind: tool_kind)
  rescue StandardError => e
    Rails.logger.warn("[Assistant] Impossible de charger le prompt synthesis : #{e.message}")
    FALLBACK_SYSTEM_PROMPT
  end

  def tool_kind_label(tool_name)
    @tool_kind_labels ||= YAML.load_file(PROMPTS_DIR.join("tool_kind_labels.yml"))
    key = tool_name.to_s.downcase
    @tool_kind_labels[key] || "#{@tool_kind_labels["default"]} (#{tool_name})"
  end

  def synthesis_user_message(merged, data_block, context_block)
    parts = []
    parts << "Demande de l'utilisateur (éventuellement avec contexte fusionné) :\n#{merged}"
    parts << context_block if context_block.present?
    parts << "--- Données système pour cette requête (démo, ne pas contredire) ---\n#{data_block}"
    parts.join("\n\n")
  end

  # ---------------------------------------------------------------------------
  # LLM wrappers
  # ---------------------------------------------------------------------------

  def build_chat(system_message)
    model = chat_model
    if github_pat?
      RubyLLM.chat(model: model, provider: :openai, assume_model_exists: true).with_instructions(system_message)
    else
      RubyLLM.chat(model: model).with_instructions(system_message)
    end
  end

  def ask_llm(chat, message)
    LlmUsageLimiter.consume!(provider: github_pat? ? :github_models : :openai)
    chat.ask(message).content.to_s
  end

  def chat_model
    if github_pat?
      ENV.fetch("OPENAI_MODEL", "openai/gpt-4o-mini")
    else
      ENV.fetch("OPENAI_MODEL", "gpt-4.1-mini")
    end
  end

  def github_pat?
    ENV["OPENAI_API_KEY"].to_s.start_with?("github_pat_")
  end

  # ---------------------------------------------------------------------------
  # Error hint messages
  # ---------------------------------------------------------------------------

  def llm_auth_failure_hint(error)
    if github_pat?
      "L'accès à GitHub Models a été refusé (clé ou modèle). Vérifie OPENAI_API_KEY (PAT github_pat_… avec droits « Models »), " \
        "OPENAI_MODEL (ex. openai/gpt-4o), et la doc https://github.com/marketplace/models — ou passe une clé OpenAI classique (sk-…) sur https://platform.openai.com"
    else
      "L'API OpenAI a refusé l'accès (#{error.class.name.demodulize}). " \
        "Vérifie OPENAI_API_KEY (sans guillemets ni espace parasite), la facturation et les limites du projet sur https://platform.openai.com " \
        "et qu'OPENAI_API_BASE ne pointe pas vers un mauvais endpoint. " \
        "Si la clé a été exposée publiquement, régénère-en une nouvelle."
    end
  end

  def llm_rate_limit_hint
    if github_pat?
      "L'API GitHub Models est temporairement saturée (limite de requêtes sur l'offre gratuite ou quota journalier). " \
        "Réessaie dans quelques minutes, teste un modèle plus léger (ex. OPENAI_MODEL=openai/gpt-4o-mini), " \
        "ou limite les appels (chaque message peut déclencher deux requêtes LLM : routeur + synthèse). " \
        "Détails : https://docs.github.com/en/github-models/use-github-models/prototyping-with-ai-models#rate-limits"
    else
      "L'API OpenAI a renvoyé une limite de débit (trop de requêtes). Réessaie dans un instant ou vérifie les quotas sur https://platform.openai.com"
    end
  end
end
