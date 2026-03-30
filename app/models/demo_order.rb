# frozen_string_literal: true

class DemoOrder < ApplicationRecord
  # Aligné sur les transporteurs des seeds (démo assistant).
  KNOWN_CARRIERS = %w[Colissimo Chronopost DPD].freeze
  # Statuts des seeds si aucune commande en base (formulaire assistant).
  DEFAULT_DEMO_STATUSES = %w[prepare en_route expedie].freeze

  has_many :demo_order_items, dependent: :destroy
  has_many :catalog_products, through: :demo_order_items

  validates :order_number, presence: true, uniqueness: true
  validates :status, presence: true
  validates :carrier, presence: true, inclusion: { in: KNOWN_CARRIERS }, on: :create

  before_validation :generate_order_number, on: :create
  before_validation :generate_tracking_number_for_carrier, on: :create

  def line_items_summary
    demo_order_items.includes(:catalog_product).map do |li|
      "#{li.catalog_product.sku} × #{li.quantity}"
    end.join(", ")
  end

  def self.distinct_statuses
    s = distinct.order(:status).pluck(:status).compact_blank.uniq
    s.presence || DEFAULT_DEMO_STATUSES
  end

  private

  def generate_order_number
    return if order_number.present?

    loop do
      self.order_number = format("ORD-%<y>d-%<n>04d", y: Time.current.year, n: rand(1000..9999))
      break unless DemoOrder.exists?(order_number: order_number)
    end
  end

  # Numéro de suivi factice cohérent avec le transporteur (pas saisi en formulaire).
  def generate_tracking_number_for_carrier
    return if tracking_number.present?
    return if carrier.blank?

    self.tracking_number = case carrier.strip
    when "Colissimo"
      "FR#{SecureRandom.random_number(900_000_000) + 100_000_000}"
    when "Chronopost"
      "CH#{SecureRandom.random_number(900_000_000) + 100_000_000}"
    when "DPD"
      "DPD#{SecureRandom.random_number(9_000_000) + 1_000_000}"
    else
      "DEMO#{SecureRandom.hex(4).upcase}"
    end
  end
end
