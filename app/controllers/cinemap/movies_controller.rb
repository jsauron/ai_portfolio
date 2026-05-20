# frozen_string_literal: true

module Cinemap
  class MoviesController < Cinemap::BaseController
    def index
      redirect_to cinemap_movies_by_year_path(year: params[:year].presence || Time.current.year)
    end

    def show
      @year = params[:year].to_i
      @movies = Movie.where(release_year: @year)
      @import_status = ImportYearService.status(@year)
      if @import_status == :missing
        ImportYearService.enqueue!(@year)
        @import_status = :importing
      end
    end

    def data
      movies = Movie.where(release_year: params[:year]).map(&:as_map_json)
      render json: movies
    end

    def status
      year = params[:year].to_i
      movie_count = Movie.where(release_year: year).count
      import_status = ImportYearService.status(year)
      ImportYearService.enqueue!(year) if import_status == :missing

      render json: {
        status: import_status.to_s,
        count: movie_count,
        ready: movie_count.positive?
      }
    end
  end
end
