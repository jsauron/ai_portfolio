# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Urban Assist avec RubyLLM" do
  it "conserve le modèle, l’historique et les paramètres de l’outil sans appel réseau" do
    allow(RubyLLM.config).to receive(:openai_api_key).and_return("test-key")
    previous = create(:message, role: "user", content: "En Bretagne ?")
    current = create(:message, chat: previous.chat, role: "user", content: "Et à Rennes ?")
    response = {
      id: "chatcmpl-test", model: "gpt-4.1-nano",
      choices: [ { index: 0, message: { role: "assistant", content: "Réponse fictive" }, finish_reason: "stop" } ],
      usage: { prompt_tokens: 10, completion_tokens: 2, total_tokens: 12 }
    }
    request = stub_request(:post, "https://api.openai.com/v1/chat/completions")
      .with do |req|
        payload = JSON.parse(req.body)
        expect(payload["model"]).to eq("gpt-4.1-nano")
        expect(payload["messages"].map { |m| m["content"] }).to include("En Bretagne ?", "Et à Rennes ?")
        parameters = payload.dig("tools", 0, "function", "parameters")
        expect(parameters["properties"].keys).to match_array(%w[zone_type zone_name sort_by min_population max_median_price_sqm budget_euros])
        true
      end.to_return(body: response.to_json, headers: { "Content-Type" => "application/json" })

    result = UrbanAssist::LlmChatService.call(chat: current.chat, user_message: current, user_content: current.content)

    expect(request).to have_been_requested.once
    expect(result.assistant_content).to eq("Réponse fictive")
  end
end
