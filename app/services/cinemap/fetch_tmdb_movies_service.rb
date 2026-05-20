# frozen_string_literal: true

require "json"
require "net/http"
require "uri"
require "concurrent"

module Cinemap
  class FetchTmdbMoviesService
    TMDB_BASE = "https://api.themoviedb.org/3"
    DISCOVER_PAGES = 10
    READ_TIMEOUT = 20
    OPEN_TIMEOUT = 10

    PROVIDER_MAP = {
      8 => :netflix,
      10 => :prime_video,
      337 => :disney_plus,
      2 => :apple_tv_plus,
      384 => :hbo_max
    }.freeze

    def initialize(year:, force: false)
      @year = year.to_i
      @force = force
    end

    def call
      existing = Movie.where(release_year: @year)
      return existing if existing.exists? && !@force

      Movie.where(release_year: @year).delete_all if @force

      api_key = CinemapConfig.tmdb_api_key
      raise ArgumentError, "TMDB_API_KEY manquante" if api_key.blank?

      (1..DISCOVER_PAGES).each do |page|
        response = get_json(
          "#{TMDB_BASE}/discover/movie?api_key=#{api_key}&primary_release_year=#{@year}&page=#{page}&language=fr-FR&region=FR"
        )
        futures = response.fetch("results", []).map do |movie|
          Concurrent::Future.execute { create_movie(movie, api_key) }
        end
        futures.each do |future|
          future.value
          Rails.logger.warn("CineMap import future rejected: #{future.reason}") if future.rejected?
        end
      end

      Movie.where(release_year: @year)
    end

    private

    def create_movie(movie, api_key)
      data = get_json("#{TMDB_BASE}/movie/#{movie['id']}?api_key=#{api_key}&language=fr-FR")
      country = pick_country(data["production_countries"])
      coords = CinemapConfig.country_coords[country["iso_3166_1"]] if country
      return unless coords

      provider_attrs = fetch_providers(movie["id"], api_key)

      Movie.create!(
        title: movie["title"],
        tmdb_id: movie["id"],
        latitude: coords[0],
        longitude: coords[1],
        poster_path: data["poster_path"],
        release_year: @year,
        **provider_attrs
      )
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.info("CineMap skip #{movie['title']}: #{e.message}")
    end

    def pick_country(production_countries)
      countries = Array(production_countries)
      countries.find { |c| CinemapConfig.country_coords.key?(c["iso_3166_1"]) } ||
        countries.find { |c| c["iso_3166_1"] == "US" }
    end

    def fetch_providers(tmdb_id, api_key)
      response = get_json("#{TMDB_BASE}/movie/#{tmdb_id}/watch/providers?api_key=#{api_key}")
      fr = response.dig("results", "FR")
      return {} unless fr

      attrs = {}
      PROVIDER_MAP.each do |provider_id, key|
        type = find_provider_type(fr, provider_id)
        next unless type

        attrs[:"#{key}_type"] = type
      end
      attrs
    rescue StandardError => e
      Rails.logger.warn("CineMap providers #{tmdb_id}: #{e.class} — #{e.message}")
      {}
    end

    def find_provider_type(fr_data, provider_id)
      %w[flatrate rent buy].each do |type|
        return type if Array(fr_data[type]).any? { |provider| provider["provider_id"] == provider_id }
      end
      nil
    end

    def get_json(url)
      uri = URI(url)
      response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        read_timeout: READ_TIMEOUT,
        open_timeout: OPEN_TIMEOUT
      ) do |http|
        http.get(uri.request_uri)
      end
      raise "TMDB HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end
  end
end
