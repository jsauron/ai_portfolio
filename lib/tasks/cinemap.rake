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
end
