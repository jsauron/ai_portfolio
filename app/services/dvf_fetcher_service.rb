# frozen_string_literal: true

require "csv"
require "net/http"
require "uri"

class DvfFetcherService
  CACHE_MONTHS = 3
  MIN_YEAR = 2020
  BASE_URL = "https://files.data.gouv.fr/geo-dvf/latest/csv"

  SKIPPED_DEPS = %w[57 67 68 976].freeze

  Result = Struct.new(:success, :inserted, :skipped, :error_message, keyword_init: true)

  class << self
    def call(insee_code:, force: false, years: 3)
      inserted = 0
      code = insee_code.to_s.strip
      dep = Dvf::DepCode.from_insee(code)
      commune = Commune.find_by(insee_code: code)

      return success_skip if dep.blank?
      return success_skip if SKIPPED_DEPS.include?(dep)

      if commune.nil?
        Rails.logger.warn("[DvfFetcherService] commune inconnue #{code}")
        return Result.new(success: false, inserted: 0, skipped: false, error_message: "Commune inconnue")
      end

      if !force && commune.dvf_last_fetched_at.present? && commune.dvf_last_fetched_at > CACHE_MONTHS.months.ago
        Rails.logger.info("[DvfFetcherService] skip cache (< #{CACHE_MONTHS} mois) #{code}")
        return success_skip
      end

      target_years(years).each do |year|
        inserted += fetch_and_upsert_year!(code, dep, year)
        sleep 0.2
      end

      commune.update_columns(
        dvf_last_fetched_at: Time.current,
        dvf_source: "datagouv_dvf",
        updated_at: Time.current
      )

      Result.new(success: true, inserted: inserted, skipped: false, error_message: nil)
    rescue Net::OpenTimeout, Net::ReadTimeout => e
      Rails.logger.error("[DvfFetcherService] timeout #{e.class}: #{e.message}")
      Result.new(success: false, inserted: inserted, skipped: false, error_message: e.message)
    rescue CSV::MalformedCSVError => e
      Rails.logger.error("[DvfFetcherService] CSV invalide: #{e.message}")
      Result.new(success: false, inserted: inserted, skipped: false, error_message: e.message)
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.error("[DvfFetcherService] enregistrement: #{e.message}")
      Result.new(success: false, inserted: inserted, skipped: false, error_message: e.message)
    rescue StandardError => e
      Rails.logger.error("[DvfFetcherService] #{e.class}: #{e.message}")
      Result.new(success: false, inserted: inserted, skipped: false, error_message: e.message)
    end

    private

    def success_skip
      Result.new(success: true, inserted: 0, skipped: true, error_message: nil)
    end

    def target_years(n)
      current = Date.today.year
      (0...n).map { |i| current - i }.select { |y| y >= MIN_YEAR }.sort
    end

    def fetch_and_upsert_year!(insee_code, dep, year)
      uri = URI("#{BASE_URL}/#{year}/communes/#{dep}/#{insee_code}.csv")
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 10
      http.read_timeout = 30

      res = http.get(uri.request_uri)
      if res.code == "404"
        Rails.logger.info("[DvfFetcherService] 404 #{uri}")
        return 0
      end
      unless res.is_a?(Net::HTTPSuccess)
        Rails.logger.warn("[DvfFetcherService] HTTP #{res.code} #{uri}")
        return 0
      end

      body = res.body.dup.force_encoding("UTF-8")
      body.sub!(/\A\xEF\xBB\xBF/, "")

      table = CSV.parse(body, headers: true)
      rows = build_rows(table, insee_code, year)
      return 0 if rows.empty?

      DvfTransaction.upsert_all(
        rows,
        unique_by: %i[id_mutation annee_source],
        update_only: %i[
          commune_name department_code date_mutation valeur_fonciere nature_mutation type_local
          surface_reelle_bati nombre_pieces_principales surface_terrain prix_m2 latitude longitude
          fetched_at source
        ]
      )
      rows.size
    end

    def build_rows(table, insee_code, year)
      now = Time.current
      by_mutation = {}

      table.each do |raw|
        h = raw.to_h.transform_keys { |k| k.to_s.strip }
        id_mut = h["id_mutation"].to_s.strip
        next if id_mut.blank?

        by_mutation[id_mut] ||= []
        by_mutation[id_mut] << h
      end

      by_mutation.filter_map do |id_mut, lines|
        priced = compute_mutation_pricing(lines)
        next if priced.blank?

        line = priced[:line]
        {
          id_mutation: id_mut,
          insee_code: insee_code.to_s,
          commune_name: line["nom_commune"].presence,
          department_code: line["code_departement"].presence,
          date_mutation: parse_date(line["date_mutation"]),
          valeur_fonciere: priced[:valeur_fonciere],
          nature_mutation: line["nature_mutation"].presence,
          type_local: priced[:type_local],
          surface_reelle_bati: priced[:surface_reelle_bati],
          nombre_pieces_principales: line["nombre_pieces_principales"].presence&.to_i,
          surface_terrain: parse_decimal(line["surface_terrain"]),
          prix_m2: priced[:prix_m2],
          latitude: line["latitude"].presence&.to_f,
          longitude: line["longitude"].presence&.to_f,
          annee_source: year,
          source: "datagouv_dvf",
          fetched_at: now,
          created_at: now,
          updated_at: now
        }
      end
    end

    # valeur_fonciere DVF = montant total de la mutation ; prix_m2 = total / somme des surfaces habitation.
    def compute_mutation_pricing(lines)
      hab = habitation_lines(lines)
      return nil if hab.empty?

      vf = parse_decimal(hab.first["valeur_fonciere"])
      return nil if vf.blank? || vf <= 0

      total_surface = hab.sum { |l| parse_decimal(l["surface_reelle_bati"]).to_f }
      return nil unless total_surface.positive?

      main = hab.max_by { |l| parse_decimal(l["surface_reelle_bati"]).to_f }
      {
        line: main,
        valeur_fonciere: vf,
        type_local: main["type_local"].presence,
        surface_reelle_bati: BigDecimal(total_surface.round(2).to_s),
        prix_m2: (vf / total_surface).round(2)
      }
    end

    def habitation_lines(lines)
      lines.select do |l|
        tl = l["type_local"].to_s.strip
        surf = parse_decimal(l["surface_reelle_bati"])
        DvfTransaction::HABITATION_TYPES.include?(tl) && surf.present? && surf.positive?
      end
    end

    def parse_decimal(val)
      return nil if val.blank?

      BigDecimal(val.to_s.tr(",", ".").strip)
    rescue ArgumentError
      nil
    end

    def parse_date(val)
      return nil if val.blank?

      Date.parse(val.to_s)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
