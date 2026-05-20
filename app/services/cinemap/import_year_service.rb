# frozen_string_literal: true

module Cinemap
  class ImportYearService
    CACHE_PREFIX = "cinemap/import"
    RUNNING_TTL = 2.hours

    def self.status(year)
      year = year.to_i
      return :ready if Movie.where(release_year: year).exists?
      return :importing if import_running?(year)

      :missing
    end

    def self.enqueue!(year)
      year = year.to_i
      return if Movie.where(release_year: year).exists?
      return if import_running?(year)

      key = running_key(year)
      return unless Rails.cache.write(key, true, expires_in: RUNNING_TTL, unless_exist: true)

      ImportYearJob.perform_later(year)
    rescue StandardError
      Rails.cache.delete(key)
      raise
    end

    def self.import!(year, force: false)
      year = year.to_i
      key = running_key(year)
      Rails.cache.write(key, true, expires_in: RUNNING_TTL)

      Cinemap::FetchTmdbMoviesService.new(year: year, force: force).call
    ensure
      Rails.cache.delete(running_key(year))
    end

    def self.import_recent_years!(count: default_import_years)
      return 0 if CinemapConfig.tmdb_api_key.blank?

      imported = 0
      years_for(count).each do |year|
        next if Movie.where(release_year: year).exists?

        import!(year)
        imported += 1
      end
      imported
    end

    def self.default_import_years
      ENV.fetch("CINEMAP_IMPORT_YEARS", "5").to_i.clamp(1, 15)
    end

    def self.years_for(count)
      current = Time.current.year
      start_year = current - count + 1
      (start_year..current).to_a
    end

    def self.import_running?(year)
      Rails.cache.read(running_key(year)).present?
    end

    def self.running_key(year)
      "#{CACHE_PREFIX}/#{year.to_i}/running"
    end
  end
end
