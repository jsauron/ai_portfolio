# frozen_string_literal: true

class Movie < ApplicationRecord
  STREAMING_PROVIDERS = {
    netflix: "Netflix",
    prime_video: "Prime Video",
    disney_plus: "Disney+",
    apple_tv_plus: "Apple TV+",
    hbo_max: "HBO Max"
  }.freeze

  validates :tmdb_id, presence: true, uniqueness: true
  validates :title, :release_year, :latitude, :longitude, presence: true

  def streaming_links
    STREAMING_PROVIDERS.filter_map do |key, name|
      type = public_send(:"#{key}_type")
      next if type.blank?

      { name: name, type: type }
    end
  end

  def tmdb_watch_url
    "https://www.themoviedb.org/movie/#{tmdb_id}/watch?locale=FR"
  end

  def as_map_json
    {
      title: title,
      latitude: latitude,
      longitude: longitude,
      poster: poster_path,
      streaming: streaming_links,
      watch_url: tmdb_watch_url
    }
  end
end
