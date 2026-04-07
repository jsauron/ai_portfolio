# frozen_string_literal: true

module UrbanAssist
  class LlmChatService
    Result = Struct.new(:assistant_content, :commune_ids, keyword_init: true)

    def self.call(chat:, user_message:, user_content:)
      ruby_llm_chat = RubyLLM.chat
        .with_tools(CommunesTool)
        .with_temperature(0.2)

      chat.messages.where.not(id: user_message.id).order(:created_at).each do |message|
        ruby_llm_chat.add_message(message)
      end

      response = ruby_llm_chat.with_instructions(UrbanAssistPrompt::SYSTEM_PROMPT).ask(user_content)

      commune_ids = extract_commune_ids(response)
      Result.new(assistant_content: response.content.to_s, commune_ids: commune_ids)
    rescue StandardError => e
      Rails.logger.error("[UrbanAssist::LlmChatService] #{e.class}: #{e.message}")
      Result.new(
        assistant_content: "Désolé, une erreur est survenue avec le service IA. Réessaie dans un instant.",
        commune_ids: []
      )
    end

    def self.extract_commune_ids(response)
      commune_ids = []
      if response.tool_calls.present?
        commune_ids = response.tool_calls
          .select { |tc| tc.tool_name == "CommunesTool" }
          .flat_map { |tc| tc.result.dig("data")&.map { |c| c["id"] } }
          .compact
      end
      if commune_ids.empty?
        commune_ids = response.content.to_s.scan(/ID\s*:\s*(\d+)/).flatten.map(&:to_i)
      end
      commune_ids
    end
  end
end
