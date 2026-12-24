# frozen_string_literal: true

require "timeout"

module UrbanAssist
  class LlmChatService
    Result = Struct.new(:assistant_content, :commune_ids, keyword_init: true)

    def self.call(chat:, user_message:, user_content:)
      github = ENV["OPENAI_API_KEY"].to_s.start_with?("github_pat_")
      model = ENV.fetch("OPENAI_MODEL", github ? "openai/gpt-4o-mini" : "gpt-4.1-nano")
      ruby_llm_chat = RubyLLM.chat(model: model, provider: :openai, protocol: :chat_completions, assume_model_exists: true)
        .with_tools(CommunesTool)
        .with_temperature(0.2)

      context_window(chat, user_message).each do |message|
        ruby_llm_chat.add_message(role: message.role.to_sym, content: message.content)
      end

      response = Timeout.timeout(UrbanAssist::Limits::LLM_TIMEOUT_SEC) do
        ruby_llm_chat.with_instructions(UrbanAssistPrompt::SYSTEM_PROMPT).ask(user_content)
      end

      commune_ids = extract_commune_ids(chat: ruby_llm_chat, response: response)
      Result.new(assistant_content: response.content.to_s, commune_ids: commune_ids)
    rescue Timeout::Error => e
      Rails.logger.error("[UrbanAssist::LlmChatService] timeout après #{UrbanAssist::Limits::LLM_TIMEOUT_SEC}s: #{e.message}")
      Result.new(
        assistant_content: "La requête a pris trop de temps. Réessaie avec une question un peu plus courte.",
        commune_ids: []
      )
    rescue StandardError => e
      Rails.logger.error("[UrbanAssist::LlmChatService] #{e.class}: #{e.message}")
      Result.new(
        assistant_content: "Désolé, une erreur est survenue avec le service IA. Réessaie dans un instant.",
        commune_ids: []
      )
    end

    def self.context_window(chat, user_message)
      chat.messages
        .where.not(id: user_message.id)
        .order(created_at: :desc)
        .limit(UrbanAssist::Limits::CONTEXT_MESSAGES)
        .to_a
        .reverse
    end

    # Réponse assistant finale : souvent sans tool_calls ; les résultats d'outil sont dans
    # les messages role :tool (contenu = Hash Ruby sérialisé via #to_s, pas du JSON strict).
    INSEE_IN_TEXT = /(?:code\s+INSEE|INSEE)\s*[:\s]*((?:2[AB]\d{3})|\d{5})\b/i.freeze
    # Hash Ruby (#inspect / #to_s) : :insee_code=>"31555" ou "insee_code"=>"31555"
    INSEE_IN_TOOL_PAYLOAD = /(?::insee_code|"insee_code")=>"((?:2[AB]\d{3}|\d{5}))"/i.freeze

    def self.extract_commune_ids(chat:, response:)
      insee_codes = insee_codes_from_tool_messages(chat)
      if insee_codes.empty?
        insee_codes = response.content.to_s.scan(INSEE_IN_TEXT).flatten.map(&:upcase).uniq
      end
      return [] if insee_codes.empty?

      Commune.where(insee_code: insee_codes).pluck(:id)
    end

    def self.insee_codes_from_tool_messages(chat)
      codes = []
      chat.messages.each do |msg|
        next unless msg.role == :tool

        codes.concat(parse_insee_codes_from_tool_content(msg.content))
      end
      codes.compact_blank.map { |c| c.to_s.upcase }.uniq
    end

    def self.parse_insee_codes_from_tool_content(content)
      s = content.to_s.strip
      return [] if s.blank?

      begin
        parsed = JSON.parse(s)
        rows = parsed["data"] if parsed.is_a?(Hash)
        if rows.is_a?(Array)
          return rows.filter_map do |row|
            next unless row.is_a?(Hash)

            row["insee_code"].presence || row[:insee_code].presence
          end
        end
      rescue JSON::ParserError
        # RubyLLM enregistre le retour Hash avec .to_s (inspect), pas du JSON.
        return s.scan(INSEE_IN_TOOL_PAYLOAD).flatten
      end

      []
    end
  end
end
