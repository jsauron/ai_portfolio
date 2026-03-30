# frozen_string_literal: true

class CatalogProduct < ApplicationRecord
  include Hashid::Rails
  include ProductFilter

  has_many :demo_order_items, dependent: :destroy
  has_many :demo_orders, through: :demo_order_items

  after_destroy :purge_orders_without_lines

  enum :stock_status, { in_stock: 0, low_stock: 1, rupture: 2 }, validate: true

  scope :ruptured,  -> { where(stock_status: :rupture) }
  scope :low_stock, -> { where(stock_status: :low_stock) }
  scope :in_stock,  -> { where("stock_quantity > 0") }

  validates :sku, presence: true, uniqueness: true
  validates :name, :category, presence: true
  validates :price_cents, :stock_quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  before_validation :generate_sku, on: :create
  before_validation :sync_stock_status_from_quantity

  def price_euros
    price_cents.to_f / 100
  end

  def sync_stock_status!
    sync_stock_status_from_quantity
    save! if stock_status_changed?
  end

  def self.distinct_categories
    where.not(category: [ nil, "" ]).distinct.order(:category).pluck(:category)
  end

  private

  def generate_sku
    return if sku.present?
    return if category.blank?

    base = category.to_s.parameterize.split("-").map { |s| s[0, 2].to_s.upcase }.join
    base = "PR" if base.blank?
    base = base[0, 6]

    loop do
      self.sku = "#{base}-#{SecureRandom.alphanumeric(3).upcase}"
      break unless CatalogProduct.exists?(sku: sku)
    end
  end

  def purge_orders_without_lines
    DemoOrder.where.missing(:demo_order_items).delete_all
  end

  def sync_stock_status_from_quantity
    self.stock_status = if stock_quantity <= 0
      :rupture
    elsif stock_quantity < 5
      :low_stock
    else
      :in_stock
    end
  end
end
