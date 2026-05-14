# frozen_string_literal: true

require "rails_helper"

RSpec.describe UrbanAssist::LlmChatService do
  describe ".context_window" do
    it "returns prior messages in chronological order, excluding the current user message" do
      chat = create(:chat)
      first = create(:message, chat: chat, role: "user", content: "premier", created_at: 2.minutes.ago)
      second = create(:message, chat: chat, role: "assistant", content: "réponse", created_at: 1.minute.ago)
      current = create(:message, chat: chat, role: "user", content: "suivant")

      window = described_class.context_window(chat, current)

      expect(window).to eq([ first, second ])
    end

    it "limits the number of context messages" do
      chat = create(:chat)
      current = create(:message, chat: chat, role: "user", content: "actuel")
      stub_const("UrbanAssist::Limits::CONTEXT_MESSAGES", 2)

      create(:message, chat: chat, role: "user", content: "ancien", created_at: 3.minutes.ago)
      middle = create(:message, chat: chat, role: "assistant", content: "milieu", created_at: 2.minutes.ago)
      recent = create(:message, chat: chat, role: "user", content: "récent", created_at: 1.minute.ago)

      window = described_class.context_window(chat, current)

      expect(window).to eq([ middle, recent ])
    end
  end

  describe ".parse_insee_codes_from_tool_content" do
    it "parses JSON tool payloads" do
      payload = { "data" => [ { "insee_code" => "31555" }, { "insee_code" => "75056" } ] }.to_json

      expect(described_class.parse_insee_codes_from_tool_content(payload)).to eq(%w[31555 75056])
    end

    it "parses Ruby hash inspect strings from RubyLLM tool messages" do
      payload = '{:data=>[{:insee_code=>"31555", :name=>"Toulouse"}]}'

      expect(described_class.parse_insee_codes_from_tool_content(payload)).to eq(%w[31555])
    end

    it "returns an empty array for blank content" do
      expect(described_class.parse_insee_codes_from_tool_content("")).to eq([])
    end
  end

  describe ".extract_commune_ids" do
    it "maps INSEE codes from tool messages to commune ids" do
      commune = create(:commune, insee_code: "31555")
      chat_double = instance_double(RubyLLM::Chat)
      tool_message = instance_double(RubyLLM::Message, role: :tool, content: '{:insee_code=>"31555"}')
      response = instance_double(RubyLLM::Message, content: "Voici Toulouse.")

      allow(chat_double).to receive(:messages).and_return([ tool_message ])

      ids = described_class.extract_commune_ids(chat: chat_double, response: response)

      expect(ids).to eq([ commune.id ])
    end

    it "falls back to INSEE codes in assistant text when tool messages are empty" do
      commune = create(:commune, insee_code: "75056")
      chat_double = instance_double(RubyLLM::Chat, messages: [])
      response = instance_double(RubyLLM::Message, content: "Code INSEE : 75056")

      ids = described_class.extract_commune_ids(chat: chat_double, response: response)

      expect(ids).to eq([ commune.id ])
    end
  end

  describe ".call" do
    let(:chat) { create(:chat) }
    let(:user_message) { create(:message, chat: chat, role: "user", content: "Toulouse ?") }

    def build_llm_chain(response_content:)
      response = instance_double(RubyLLM::Message, content: response_content)
      ask_chain = instance_double(RubyLLM::Chat)
      instructed_chat = instance_double(RubyLLM::Chat)
      configured_chat = instance_double(RubyLLM::Chat)
      base_chat = instance_double(RubyLLM::Chat)

      allow(RubyLLM).to receive(:chat).and_return(base_chat)
      allow(base_chat).to receive(:with_tools).with(CommunesTool).and_return(configured_chat)
      allow(configured_chat).to receive(:with_temperature).with(0.2).and_return(configured_chat)
      allow(configured_chat).to receive(:add_message)
      allow(configured_chat).to receive(:with_instructions).with(UrbanAssistPrompt::SYSTEM_PROMPT).and_return(instructed_chat)
      allow(instructed_chat).to receive(:ask).with("Toulouse ?").and_return(response)
      allow(configured_chat).to receive(:messages).and_return([])

      response
    end

    it "returns assistant content and commune ids on success" do
      build_llm_chain(response_content: "Voici Toulouse (code INSEE 31555).")
      create(:commune, insee_code: "31555")

      result = described_class.call(chat: chat, user_message: user_message, user_content: "Toulouse ?")

      expect(result.assistant_content).to include("Toulouse")
      expect(result.commune_ids).not_to be_empty
    end

    it "returns a timeout message when the LLM call exceeds the limit" do
      configured_chat = instance_double(RubyLLM::Chat)
      base_chat = instance_double(RubyLLM::Chat)

      allow(RubyLLM).to receive(:chat).and_return(base_chat)
      allow(base_chat).to receive(:with_tools).and_return(configured_chat)
      allow(configured_chat).to receive(:with_temperature).and_return(configured_chat)
      allow(configured_chat).to receive(:add_message)
      allow(configured_chat).to receive(:with_instructions).and_return(configured_chat)
      allow(configured_chat).to receive(:ask).and_raise(Timeout::Error, "execution expired")
      stub_const("UrbanAssist::Limits::LLM_TIMEOUT_SEC", 1)

      result = described_class.call(chat: chat, user_message: user_message, user_content: "Toulouse ?")

      expect(result.assistant_content).to include("trop de temps")
      expect(result.commune_ids).to eq([])
    end

    it "returns a generic error message when the LLM call fails" do
      configured_chat = instance_double(RubyLLM::Chat)
      base_chat = instance_double(RubyLLM::Chat)

      allow(RubyLLM).to receive(:chat).and_return(base_chat)
      allow(base_chat).to receive(:with_tools).and_return(configured_chat)
      allow(configured_chat).to receive(:with_temperature).and_return(configured_chat)
      allow(configured_chat).to receive(:add_message)
      allow(configured_chat).to receive(:with_instructions).and_return(configured_chat)
      allow(configured_chat).to receive(:ask).and_raise(StandardError, "API down")

      result = described_class.call(chat: chat, user_message: user_message, user_content: "Toulouse ?")

      expect(result.assistant_content).to include("erreur est survenue")
      expect(result.commune_ids).to eq([])
    end
  end
end
