# frozen_string_literal: true

require "rails_helper"

RSpec.describe FramingController, type: :controller do
  routes { Rails.application.routes }

  describe "POST #analyze" do
    it "bloque l'analyse quand Turnstile rejette la requête" do
      allow(TurnstileVerification).to receive(:enabled?).and_return(true)
      allow(TurnstileVerification).to receive(:call).and_return(
        TurnstileVerification::Result.new(success?: false, error_codes: [ "invalid-input-response" ])
      )
      allow(FramingBenchmarkService).to receive(:analyze)

      post :analyze, params: { benchmark: { secteur: "textile" } }, format: :json

      expect(response).to have_http_status(:forbidden)
      expect(FramingBenchmarkService).not_to have_received(:analyze)
    end
  end
end
