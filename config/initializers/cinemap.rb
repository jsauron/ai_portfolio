# frozen_string_literal: true

# CinéMap — clés API (prod : variables Render TMDB_API_KEY + MAPBOX_ACCESS_TOKEN,
# ou credentials Rails mapbox/token + tmdb/api_key). Mapbox : token public pk.*,
# autoriser l’URL prod dans les restrictions du dashboard Mapbox.
module CinemapConfig
  def self.tmdb_api_key
    ENV["TMDB_API_KEY"].presence || Rails.application.credentials.dig(:tmdb, :api_key)
  end

  def self.mapbox_token
    ENV["MAPBOX_ACCESS_TOKEN"].presence || Rails.application.credentials.dig(:mapbox, :token)
  end

  def self.country_coords
    @country_coords ||= YAML.load_file(Rails.root.join("config/countries.yml")).freeze
  end
end
