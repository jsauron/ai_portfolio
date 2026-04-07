# frozen_string_literal: true

class DvfAggregatorService
  Result = Struct.new(:success, :updated, :error_message, keyword_init: true)

  class << self
    def call(insee_code:, years: 3)
      code = insee_code.to_s.strip
      commune = Commune.find_by(insee_code: code)
      if commune.nil?
        Rails.logger.warn("[DvfAggregatorService] commune inconnue #{code}")
        return Result.new(success: false, updated: false, error_message: "Commune inconnue")
      end

      stats = DvfTransaction.aggregate_for_commune(code, years: years)

      if stats[:total_transactions].to_i.zero?
        Rails.logger.info("[DvfAggregatorService] pas de transaction habitation pour #{commune.name} (#{code})")
        return Result.new(success: true, updated: false, error_message: nil)
      end

      commune.update!(
        avg_price_sqm: stats[:avg_price_sqm],
        median_price_sqm: stats[:median_price_sqm],
        total_transactions: stats[:total_transactions],
        transactions_last_year: stats[:transactions_last_year],
        price_evolution_1y: stats[:price_evolution_1y],
        last_updated: Date.today,
        dvf_source: "datagouv_dvf"
      )

      Rails.logger.info(
        "[DvfAggregatorService] #{commune.name} (#{code}) — moy: #{stats[:avg_price_sqm]} €/m², " \
        "médiane: #{stats[:median_price_sqm]}, tx: #{stats[:total_transactions]}"
      )

      Result.new(success: true, updated: true, error_message: nil)
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.error("[DvfAggregatorService] #{e.message}")
      Result.new(success: false, updated: false, error_message: e.message)
    rescue StandardError => e
      Rails.logger.error("[DvfAggregatorService] #{e.class}: #{e.message}")
      Result.new(success: false, updated: false, error_message: e.message)
    end
  end
end
