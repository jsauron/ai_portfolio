# frozen_string_literal: true

namespace :dvf do
  def dvf_table_ready?
    ActiveRecord::Base.connection.data_source_exists?("dvf_transactions")
  end

  def dvf_sleep_seconds
    ENV.fetch("DVF_SLEEP", "0.2").to_f
  end

  def run_import_all_communes(force:)
    abort "Table dvf_transactions absente — lancez db:migrate." unless dvf_table_ready?

    n = Commune.count
    puts "Import DVF data.gouv — #{n} commune(s), force=#{force} (pause #{dvf_sleep_seconds}s entre communes)…"

    ok = 0
    ko = 0
    Commune.find_each.with_index do |c, i|
      print "\r  [#{i + 1}/#{n}] #{c.insee_code} #{c.name.to_s.truncate(24)}    "
      $stdout.flush
      run_import(c.insee_code, force: force) ? (ok += 1) : (ko += 1)
      sleep dvf_sleep_seconds
    end
    puts "\nTerminé — réussites: #{ok}, échecs: #{ko}"
    puts "Stats: bin/rails dvf:stats"
  end

  def run_import(insee_code, force: false)
    code = insee_code.to_s.strip
    f = DvfFetcherService.call(insee_code: code, force: force)
    if !f.success
      puts "  ✗ fetch #{code} — #{f.error_message}"
      return false
    end
    if f.skipped
      puts "  ↷ fetch #{code} — ignoré (cache ou dept. exclu)"
    else
      puts "  ✓ fetch #{code} — #{f.inserted} ligne(s) upsert"
    end

    a = DvfAggregatorService.call(insee_code: code, years: 3)
    if !a.success
      puts "  ✗ agrégat #{code} — #{a.error_message}"
      return false
    end
    puts(a.updated ? "  ✓ agrégat #{code} — commune mise à jour" : "  ↷ agrégat #{code} — pas de données habitation")
    true
  end

  desc "Import DVF pour toutes les communes. Cache 3 mois sauf DVF_FORCE=1. Très long (des heures)."
  task import_all: :environment do
    force = ENV["DVF_FORCE"].present?
    run_import_all_communes(force: force)
  end

  desc "Import DVF pour toutes les communes en forçant le re-téléchargement (ignore le cache 3 mois). Très long."
  task import_all_force: :environment do
    run_import_all_communes(force: true)
  end

  desc "Import une commune : rails \"dvf:import[77108]\" ou force : rails \"dvf:import[77108,force]\""
  task :import, %i[insee force] => :environment do |_t, args|
    abort "Table dvf_transactions absente — lancez db:migrate." unless dvf_table_ready?

    insee = args[:insee].presence || abort("Usage: rails \"dvf:import[77108]\"")
    force = args[:force].to_s.downcase == "force"
    run_import(insee, force: force)
  end

  desc "Import par département. Optionnel: DVF_FORCE=1. rails \"dvf:import_by_dep[77]\""
  task :import_by_dep, [ :dep ] => :environment do |_t, args|
    abort "Table dvf_transactions absente — lancez db:migrate." unless dvf_table_ready?

    dep = args[:dep].to_s.strip.presence || abort('Usage: rails "dvf:import_by_dep[77]"')
    force = ENV["DVF_FORCE"].present?
    scope =
      if dep.length == 2 && dep.match?(/\A\d{2}\z/)
        Commune.where("insee_code LIKE ?", "#{dep}%")
      elsif dep.match?(/\A(2A|2B)\z/i)
        Commune.where("insee_code ILIKE ?", "#{dep.upcase}%")
      elsif dep.length == 3 && dep.match?(/\A97[1-6]\z/)
        Commune.where("insee_code LIKE ?", "#{dep}%")
      else
        Commune.where(department: dep)
      end

    n = scope.count
    puts "Import DVF pour #{n} commune(s) (dept #{dep}), force=#{force}…"
    ok = 0
    ko = 0
    scope.find_each do |c|
      run_import(c.insee_code, force: force) ? (ok += 1) : (ko += 1)
      sleep dvf_sleep_seconds
    end
    puts "Terminé — OK: #{ok}, échecs: #{ko}"
  end

  desc "Statistiques table DVF"
  task stats: :environment do
    unless dvf_table_ready?
      puts "Table dvf_transactions absente."
      next
    end

    puts "Transactions DVF : #{DvfTransaction.count}"
    puts "Communes avec fetch DVF : #{Commune.where.not(dvf_last_fetched_at: nil).count}"
    puts "Par source : #{Commune.group(:dvf_source).count.inspect}"
  end
end
