# frozen_string_literal: true

module Cinemap
  class BaseController < ApplicationController
    layout "cinemap"

    before_action :require_cinemap_credentials!

    private

    def require_cinemap_credentials!
      return if CinemapConfig.tmdb_api_key.present? && CinemapConfig.mapbox_token.present?

      redirect_to root_path, alert: "CinéMap est indisponible : clés TMDB ou Mapbox manquantes."
    end
  end
end
