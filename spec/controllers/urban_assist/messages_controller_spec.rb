# frozen_string_literal: true

require "rails_helper"

RSpec.describe UrbanAssist::MessagesController, type: :controller do
  routes { Rails.application.routes }

  let(:visitor_token) { SecureRandom.uuid }

  before do
    session[:urban_assist_visitor_token] = visitor_token
    allow(UrbanAssist::LlmChatService).to receive(:call).and_return(llm_result)
  end

  let(:llm_result) do
    UrbanAssist::LlmChatService::Result.new(
      assistant_content: "Voici quelques communes intéressantes.",
      commune_ids: []
    )
  end

  describe "POST #create" do
    it "creates a chat, persists messages, and redirects to the workspace" do
      expect do
        post :create, params: { message: { content: "Où acheter autour de Toulouse ?" } }
      end.to change(Chat, :count).by(1)
        .and change(Message, :count).by(2)

      chat = Chat.last
      expect(response).to redirect_to(urban_assist_root_path(chat_id: chat.id))
      expect(chat.visitor_token).to eq(visitor_token)
      expect(chat.messages.pluck(:role)).to eq(%w[user assistant])
      expect(chat.title).to eq("Où acheter autour de Toulouse ?")
    end

    it "appends to an existing chat when chat_id is provided" do
      chat = create(:chat, visitor_token: visitor_token)

      expect do
        post :create, params: { chat_id: chat.id, message: { content: "Et côté budget ?" } }
      end.to change(Chat, :count).by(0)
        .and change(Message, :count).by(2)

      expect(response).to redirect_to(urban_assist_root_path(chat_id: chat.id))
    end

    it "redirects without creating messages when content is blank" do
      expect do
        post :create, params: { message: { content: "   " } }
      end.not_to change(Message, :count)

      expect(response).to redirect_to(urban_assist_root_path)
    end

    it "bloque le message quand Turnstile rejette la requête" do
      allow(TurnstileVerification).to receive(:enabled?).and_return(true)
      allow(TurnstileVerification).to receive(:call).and_return(
        TurnstileVerification::Result.new(success?: false, error_codes: [ "invalid-input-response" ])
      )

      expect do
        post :create, params: { message: { content: "Toulouse" } }
      end.not_to change(Message, :count)

      expect(response).to redirect_to(urban_assist_root_path)
      expect(UrbanAssist::LlmChatService).not_to have_received(:call)
    end

    it "ignores a client-supplied role parameter" do
      post :create, params: { message: { content: "Test", role: "assistant" } }

      expect(Chat.last.messages.find_by(role: "user").content).to eq("Test")
    end

    it "stores suggested commune ids in the session" do
      commune = create(:commune)
      allow(UrbanAssist::LlmChatService).to receive(:call).and_return(
        UrbanAssist::LlmChatService::Result.new(
          assistant_content: "Toulouse",
          commune_ids: [ commune.id ]
        )
      )

      post :create, params: { message: { content: "Toulouse" } }

      expect(session[:urban_assist_suggested_commune_ids]).to eq([ commune.id ])
    end
  end
end
