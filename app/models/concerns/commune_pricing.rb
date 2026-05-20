# frozen_string_literal: true

module CommunePricing
  extend ActiveSupport::Concern

  # Médiane très en dessous de la moyenne → souvent lot DVF mal ventilé ou seed incohérent.
  MEDIAN_AVG_RATIO_FLOOR = 0.55
  MIN_PLAUSIBLE_PRICE_SQM = 200
  MAX_PLAUSIBLE_PRICE_SQM = 25_000

  def effective_median_price_sqm
    median = median_price_sqm
    return nil if median.blank?

    avg = avg_price_sqm
    return median if avg.blank?

    median_f = median.to_f
    avg_f = avg.to_f
    return median if avg_f.zero?
    return median unless median_price_suspect?

    BigDecimal(avg_f.round(2).to_s)
  end

  def median_price_suspect?
    median = median_price_sqm
    return false if median.blank?

    median_f = median.to_f
    return true if median_f < MIN_PLAUSIBLE_PRICE_SQM
    return true if median_f > MAX_PLAUSIBLE_PRICE_SQM

    avg = avg_price_sqm
    return false if avg.blank?

    median_f < (avg.to_f * MEDIAN_AVG_RATIO_FLOOR)
  end

  def median_price_source
    return :none if median_price_sqm.blank?
    return :median unless median_price_suspect?

    :avg_fallback
  end

  class_methods do
    def effective_median_price_lte_sql
      @effective_median_price_lte_sql ||= <<~SQL.squish.freeze
        COALESCE(
          CASE
            WHEN median_price_sqm IS NOT NULL
                 AND avg_price_sqm IS NOT NULL
                 AND (
                   median_price_sqm < #{MIN_PLAUSIBLE_PRICE_SQM}
                   OR median_price_sqm > #{MAX_PLAUSIBLE_PRICE_SQM}
                   OR median_price_sqm < avg_price_sqm * #{MEDIAN_AVG_RATIO_FLOOR}
                 )
            THEN avg_price_sqm
            ELSE median_price_sqm
          END,
          median_price_sqm
        ) <= ?
      SQL
    end

    def with_effective_median_lte(cap)
      where.not(median_price_sqm: nil)
        .where(sanitize_sql_array([ effective_median_price_lte_sql, cap ]))
    end
  end
end
