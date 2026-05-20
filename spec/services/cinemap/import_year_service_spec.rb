# frozen_string_literal: true

require "rails_helper"

RSpec.describe Cinemap::ImportYearService do
  describe ".status" do
    it "returns ready when movies exist" do
      Movie.create!(
        title: "Test",
        release_year: 2024,
        tmdb_id: 42,
        latitude: 48.0,
        longitude: 2.0
      )

      expect(described_class.status(2024)).to eq(:ready)
    end

    it "returns importing when cache flag is set" do
      allow(Rails.cache).to receive(:read).with(described_class.running_key(1999)).and_return(true)

      expect(described_class.status(1999)).to eq(:importing)
    end
  end

  describe ".years_for" do
    it "returns the last N years including current year" do
      current = Time.current.year
      expect(described_class.years_for(3)).to eq([ current - 2, current - 1, current ])
    end
  end
end
