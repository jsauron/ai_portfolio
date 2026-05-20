# frozen_string_literal: true

require "rails_helper"

RSpec.describe CommunePricing do
  let(:commune) do
    Commune.new(
      insee_code: "77255",
      name: "Livry-sur-Seine",
      median_price_sqm: 576.92,
      avg_price_sqm: 1323.22
    )
  end

  describe "#median_price_suspect?" do
    it "returns true when median is far below average" do
      expect(commune.median_price_suspect?).to be true
    end

    it "returns false for coherent prices" do
      commune.median_price_sqm = 2800
      commune.avg_price_sqm = 3000
      expect(commune.median_price_suspect?).to be false
    end
  end

  describe "#effective_median_price_sqm" do
    it "falls back to average when median is suspect" do
      expect(commune.effective_median_price_sqm).to eq(BigDecimal("1323.22"))
    end

    it "keeps median when coherent" do
      commune.median_price_sqm = 2800
      expect(commune.effective_median_price_sqm).to eq(BigDecimal("2800"))
    end
  end
end
