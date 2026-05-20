# frozen_string_literal: true

class DvfTransaction < ApplicationRecord
  HABITATION_TYPES = %w[Maison Appartement].freeze
  MIN_PLAUSIBLE_PRIX_M2 = CommunePricing::MIN_PLAUSIBLE_PRICE_SQM
  MAX_PLAUSIBLE_PRIX_M2 = CommunePricing::MAX_PLAUSIBLE_PRICE_SQM

  belongs_to :commune, foreign_key: :insee_code, primary_key: :insee_code, optional: true, inverse_of: :dvf_transactions

  validates :id_mutation, presence: true
  validates :insee_code, presence: true

  scope :habitation, -> { where(type_local: HABITATION_TYPES) }
  scope :for_commune, ->(code) { where(insee_code: code.to_s) }
  scope :with_prix_m2, -> { where.not(prix_m2: nil).where("prix_m2 > 0") }

  scope :recent, lambda { |years: 3|
    cutoff = Date.new(Date.today.year - (years - 1), 1, 1)
    where("date_mutation >= ?", cutoff)
  }

  def self.aggregate_for_commune(insee_code, years: 3)
    code = insee_code.to_s
    cutoff = Date.new(Date.today.year - (years - 1), 1, 1)
    last_year = Date.today.year - 1
    prev_year = Date.today.year - 2

    sql = <<~SQL.squish
      SELECT AVG(prix_m2) AS avg_p,
             PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY prix_m2) AS med_p,
             COUNT(DISTINCT id_mutation) AS total_tx,
             COUNT(DISTINCT id_mutation) FILTER (WHERE EXTRACT(YEAR FROM date_mutation)::integer = ?) AS tx_ly
      FROM dvf_transactions
      WHERE insee_code = ?
        AND type_local IN ('Maison', 'Appartement')
        AND prix_m2 IS NOT NULL AND prix_m2 > 0
        AND prix_m2 BETWEEN #{MIN_PLAUSIBLE_PRIX_M2} AND #{MAX_PLAUSIBLE_PRIX_M2}
        AND date_mutation >= ?
    SQL

    row = connection.select_one(sanitize_sql_array([ sql, last_year, code, cutoff ]))

    avg_price = row["avg_p"]
    median_price = row["med_p"]
    total_tx = row["total_tx"].to_i
    tx_last_year = row["tx_ly"].to_i

    base = habitation.with_prix_m2.for_commune(code).where("date_mutation >= ?", cutoff)
    evo = price_evolution_year_over_year(base, last_year, prev_year)

    {
      avg_price_sqm: avg_price.present? ? BigDecimal(avg_price.to_s).round(2) : nil,
      median_price_sqm: median_price.present? ? BigDecimal(median_price.to_s).round(2) : nil,
      total_transactions: total_tx,
      transactions_last_year: tx_last_year,
      price_evolution_1y: evo
    }
  end

  def self.price_evolution_year_over_year(relation, year_a, year_b)
    avg_a = relation.where("EXTRACT(YEAR FROM date_mutation)::integer = ?", year_a).average(:prix_m2)
    avg_b = relation.where("EXTRACT(YEAR FROM date_mutation)::integer = ?", year_b).average(:prix_m2)
    return nil if avg_a.blank? || avg_b.blank?

    b = avg_b.to_f
    return nil if b.zero?

    (((avg_a.to_f - b) / b) * 100).round(2)
  end
  private_class_method :price_evolution_year_over_year
end
