# frozen_string_literal: true

namespace :cinemap do
  desc "Import TMDB movies for one year (default: current year)"
  task :import, [ :year ] => :environment do |_task, args|
    year = (args[:year] || Time.current.year).to_i
    Cinemap::ImportYearService.import!(year)
    count = Movie.where(release_year: year).count
    puts "CinéMap #{year}: #{count} film(s) en base."
  end

  desc "Re-import one year (refresh streaming links)"
  task :refresh, [ :year ] => :environment do |_task, args|
    year = (args[:year] || Time.current.year).to_i
    Cinemap::ImportYearService.import!(year, force: true)
    count = Movie.where(release_year: year).count
    puts "CinéMap #{year} refreshed: #{count} film(s)."
  end

  desc "Import recent years (CINEMAP_IMPORT_YEARS, default 5)"
  task import_recent: :environment do
    count = Cinemap::ImportYearService.default_import_years
    years = Cinemap::ImportYearService.years_for(count)
    puts "CinéMap pre-import #{years.first}..#{years.last}…"
    imported = Cinemap::ImportYearService.import_recent_years!(count: count)
    total = Movie.where(release_year: years).group(:release_year).count
    puts "Années importées cette exécution: #{imported}"
    puts "Films par année: #{total.sort.to_h}"
  end

  desc "Backfill a range of years without forcing re-import (cinemap:backfill[START,END])"
  task :backfill, %i[start_year end_year] => :environment do |_task, args|
    start_year = args[:start_year].to_i
    end_year = args[:end_year].to_i
    raise ArgumentError, "start_year and end_year are required" if start_year.zero? || end_year.zero?

    range = (start_year..end_year).to_a
    puts "CinéMap backfill #{range.first}..#{range.last} (sans force)…"

    imported = 0
    skipped = 0

    range.each do |year|
      if Movie.where(release_year: year).exists?
        skipped += 1
        next
      end

      Cinemap::ImportYearService.import!(year)
      count = Movie.where(release_year: year).count
      imported += 1
      puts "  #{year}: #{count} film(s) en base."
    end

    puts "Backfill terminé. Années importées: #{imported}, déjà présentes: #{skipped}."
  end

  desc "Backfill only missing years in a range (cinemap:backfill_missing[START,END])"
  task :backfill_missing, %i[start_year end_year] => :environment do |_task, args|
    start_year = args[:start_year].to_i
    end_year = args[:end_year].to_i
    raise ArgumentError, "start_year and end_year are required" if start_year.zero? || end_year.zero?

    range = (start_year..end_year).to_a
    missing_years = range.reject { |year| Movie.where(release_year: year).exists? }

    if missing_years.empty?
      puts "Aucune année manquante entre #{start_year} et #{end_year}."
      next
    end

    puts "CinéMap backfill_missing pour #{missing_years.first}..#{missing_years.last} (#{missing_years.size} année(s))…"

    missing_years.each do |year|
      Cinemap::ImportYearService.import!(year)
      count = Movie.where(release_year: year).count
      puts "  #{year}: #{count} film(s) en base."
    end

    puts "Backfill_missing terminé."
  end
end
