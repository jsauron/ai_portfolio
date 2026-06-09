# frozen_string_literal: true

require "rails_helper"

RSpec.describe AssistantController, type: :controller do
  routes { Rails.application.routes }

  describe "POST #chat" do
    it "bloque l'appel IA quand Turnstile rejette la requête" do
      allow(TurnstileVerification).to receive(:enabled?).and_return(true)
      allow(TurnstileVerification).to receive(:call).and_return(
        TurnstileVerification::Result.new(success?: false, error_codes: [ "invalid-input-response" ])
      )
      allow(AssistantChatService).to receive(:call)

      post :chat, params: { message: "Bonjour" }, format: :json

      expect(response).to have_http_status(:forbidden)
      expect(AssistantChatService).not_to have_received(:call)
    end

    it "appelle l'assistant quand Turnstile valide la requête" do
      allow(TurnstileVerification).to receive(:enabled?).and_return(true)
      allow(TurnstileVerification).to receive(:call).and_return(
        TurnstileVerification::Result.new(success?: true, error_codes: [])
      )
      allow(AssistantChatService).to receive(:call).and_return(
        AssistantChatResult.ok(reply: "Bonjour", session_ctx: {})
      )

      post :chat, params: { message: "Bonjour", turnstile_token: "token" }, format: :json

      expect(response).to have_http_status(:ok)
      expect(AssistantChatService).to have_received(:call)
    end
  end
end
