# frozen_string_literal: true

require "rails_helper"

RSpec.describe TurnstileVerification do
  before do
    allow(ENV).to receive(:[]).and_call_original
  end

  it "est désactivé quand une clé manque" do
    allow(ENV).to receive(:[]).with("TURNSTILE_SITE_KEY").and_return("")
    allow(ENV).to receive(:[]).with("TURNSTILE_SECRET_KEY").and_return("secret")

    expect(described_class).not_to be_enabled
    expect(described_class.call(token: nil, remote_ip: "203.0.113.10")).to be_success
  end

  it "refuse une vérification configurée sans token" do
    allow(ENV).to receive(:[]).with("TURNSTILE_SITE_KEY").and_return("site")
    allow(ENV).to receive(:[]).with("TURNSTILE_SECRET_KEY").and_return("secret")

    result = described_class.call(token: "", remote_ip: "203.0.113.10")

    expect(result).not_to be_success
    expect(result.error_codes).to include("missing-input-response")
  end

  it "valide le token auprès de Cloudflare" do
    allow(ENV).to receive(:[]).with("TURNSTILE_SITE_KEY").and_return("site")
    allow(ENV).to receive(:[]).with("TURNSTILE_SECRET_KEY").and_return("secret")
    stub_request(:post, "https://challenges.cloudflare.com/turnstile/v0/siteverify")
      .with(body: hash_including("response" => "token", "secret" => "secret", "remoteip" => "203.0.113.10"))
      .to_return(status: 200, body: { success: true }.to_json)

    expect(described_class.call(token: "token", remote_ip: "203.0.113.10")).to be_success
  end
end
