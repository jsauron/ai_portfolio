# frozen_string_literal: true

require "rails_helper"

RSpec.describe "CineMap::MoviesController", type: :request do
  before do
    allow(CinemapConfig).to receive_messages(tmdb_api_key: "test-tmdb", mapbox_token: "test-mapbox")
  end

  describe "GET /cinemap" do
    it "redirects to the current year map" do
      get cinemap_root_path
      expect(response).to redirect_to(cinemap_movies_by_year_path(year: Time.current.year))
    end
  end

  describe "GET /cinemap/movies/:year/data" do
    it "returns movies as json" do
      Movie.create!(
        title: "Test Film",
        release_year: 2024,
        tmdb_id: 99_001,
        latitude: 48.8,
        longitude: 2.3,
        netflix_type: "flatrate"
      )

      get cinemap_movies_data_path(year: 2024)

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body.first["title"]).to eq("Test Film")
      expect(body.first["streaming"].first["name"]).to eq("Netflix")
      expect(body.first["watch_url"]).to eq("https://www.themoviedb.org/movie/99001/watch?locale=FR")
    end
  end

  describe "GET /cinemap/movies/:year/status" do
    it "returns ready when movies exist" do
      Movie.create!(
        title: "Cached Film",
        release_year: 2023,
        tmdb_id: 88_001,
        latitude: 40.0,
        longitude: -74.0
      )

      get cinemap_movies_status_path(year: 2023)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include("status" => "ready", "ready" => true, "count" => 1)
    end
  end
end
