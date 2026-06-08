# frozen_string_literal: true

require "rails_helper"

RSpec.describe LlmUsageLimiter do
  before do
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("OPENAI_APP_DAILY_REQUEST_LIMIT", described_class::DEFAULT_APP_DAILY_LIMIT).and_return("10")
    allow(ENV).to receive(:fetch).with("OPENAI_SESSION_DAILY_REQUEST_LIMIT", described_class::DEFAULT_SESSION_DAILY_LIMIT).and_return("2")
  end

  it "ne limite pas GitHub Models" do
    expect do
      3.times { described_class.consume!(provider: :github_models, usage_key: "s1") }
    end.not_to raise_error
  end

  it "bloque OpenAI au-delà du quota session/jour" do
    described_class.consume!(provider: :openai, usage_key: "s1")
    described_class.consume!(provider: :openai, usage_key: "s1")

    expect do
      described_class.consume!(provider: :openai, usage_key: "s1")
    end.to raise_error(LlmUsageLimiter::LimitExceeded, /session/)
  end
end
