# frozen_string_literal: true

require "rails_helper"

RSpec.describe Dvf::DepCode do
  describe ".from_insee" do
    it "métropole 2 premiers chiffres" do
      expect(described_class.from_insee("77108")).to eq("77")
    end

    it "Corse 2A / 2B" do
      expect(described_class.from_insee("2A004")).to eq("2A")
      expect(described_class.from_insee("2B123")).to eq("2B")
    end

    it "DOM 971–976" do
      expect(described_class.from_insee("97201")).to eq("972")
      expect(described_class.from_insee("97601")).to eq("976")
    end
  end
end
