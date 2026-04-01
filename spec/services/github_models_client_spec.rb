# frozen_string_literal: true

require "rails_helper"

RSpec.describe GithubModelsClient do
  let(:base) { "https://models.github.ai/inference" }
  let(:token) { "gh-test-token" }
  let(:client) { described_class.new(token: token) }

  def chat_success_body(content)
    {
      "choices" => [ { "message" => { "content" => content } } ],
      "usage" => { "total_tokens" => 10 }
    }.to_json
  end

  def embed_success_body(embedding)
    {
      "data" => [ { "index" => 0, "embedding" => embedding } ]
    }.to_json
  end

  describe "#chat" do
    it "retourne le contenu assistant" do
      stub_request(:post, "#{base}/chat/completions")
        .with(headers: { "Authorization" => "Bearer #{token}" })
        .to_return(status: 200, body: chat_success_body("Bonjour"), headers: { "Content-Type" => "application/json" })

      text = client.chat(messages: [ { role: "user", content: "Hi" } ], max_tokens: 50)
      expect(text).to eq("Bonjour")
    end

    it "lève ApiError sans token" do
      expect do
        described_class.new(token: nil).chat(messages: [ { role: "user", content: "x" } ])
      end.to raise_error(GithubModelsClient::ApiError, /GITHUB_TOKEN/)
    end

    it "réessaie sur 429 puis réussit" do
      stub_request(:post, "#{base}/chat/completions")
        .to_return(
          { status: 429, headers: { "Retry-After" => "0" }, body: "{}" },
          { status: 200, body: chat_success_body("ok"), headers: { "Content-Type" => "application/json" } }
        )

      text = client.chat(messages: [ { role: "user", content: "x" } ])
      expect(text).to eq("ok")
    end

    it "lève ApiError sur HTTP 500" do
      stub_request(:post, "#{base}/chat/completions")
        .to_return(status: 500, body: "fail")

      expect do
        client.chat(messages: [ { role: "user", content: "x" } ])
      end.to raise_error(GithubModelsClient::ApiError, /HTTP 500/)
    end

    it "échoue après timeouts réseau (OpenTimeout → ApiError après retries)" do
      stub_request(:post, "#{base}/chat/completions").to_timeout

      expect do
        client.chat(messages: [ { role: "user", content: "x" } ])
      end.to raise_error(GithubModelsClient::ApiError)
    end
  end

  describe "#embed" do
    it "retourne un vecteur" do
      vec = Array.new(8) { 0.1 }
      stub_request(:post, "#{base}/embeddings")
        .to_return(status: 200, body: embed_success_body(vec), headers: { "Content-Type" => "application/json" })

      out = client.embed(input: "test")
      expect(out).to eq(vec)
    end
  end

  describe "#chat_json" do
    it "parse un JSON valide dans la réponse" do
      stub_request(:post, "#{base}/chat/completions")
        .to_return(
          status: 200,
          body: chat_success_body({ "ok" => true }.to_json),
          headers: { "Content-Type" => "application/json" }
        )

      parsed = client.chat_json(messages: [ { role: "user", content: "x" } ])
      expect(parsed).to eq("ok" => true)
    end

    it "lève JsonParseError si le contenu n’est pas du JSON" do
      stub_request(:post, "#{base}/chat/completions")
        .to_return(
          status: 200,
          body: chat_success_body("pas du json"),
          headers: { "Content-Type" => "application/json" }
        )

      expect do
        client.chat_json(messages: [ { role: "user", content: "x" } ])
      end.to raise_error(GithubModelsClient::JsonParseError)
    end
  end

  describe ".chat / .embed / .chat_json (delegates)" do
    it "délègue aux instances" do
      stub_request(:post, "#{base}/chat/completions")
        .to_return(status: 200, body: chat_success_body("d"), headers: { "Content-Type" => "application/json" })

      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("GITHUB_TOKEN").and_return(token)
      allow(ENV).to receive(:[]).with("OPENAI_API_KEY").and_return(nil)

      expect(described_class.chat(messages: [ { role: "user", content: "z" } ])).to eq("d")
    end
  end
end
