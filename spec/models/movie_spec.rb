# frozen_string_literal: true

require "rails_helper"

RSpec.describe Movie, type: :model do
  subject(:movie) do
    described_class.new(
      title: "Inception",
      release_year: 2010,
      tmdb_id: 27_217,
      latitude: 34.0,
      longitude: -118.0
    )
  end

  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:release_year) }
  it { is_expected.to validate_presence_of(:tmdb_id) }
  it { is_expected.to validate_uniqueness_of(:tmdb_id) }

  describe "#streaming_links" do
    it "returns only providers with a type" do
      movie.netflix_type = "flatrate"
      movie.save!

      expect(movie.streaming_links).to eq([ { name: "Netflix", type: "flatrate" } ])
    end
  end

  describe "#tmdb_watch_url" do
    it "builds the TMDB France watch page from tmdb_id" do
      expect(movie.tmdb_watch_url).to eq("https://www.themoviedb.org/movie/27217/watch?locale=FR")
    end
  end

  describe "#as_map_json" do
    it "includes watch_url for the popup CTA" do
      movie.netflix_type = "flatrate"
      movie.save!

      expect(movie.as_map_json[:watch_url]).to eq(movie.tmdb_watch_url)
    end
  end
end
