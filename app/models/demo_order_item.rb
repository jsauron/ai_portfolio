# frozen_string_literal: true

class DemoOrderItem < ApplicationRecord
  belongs_to :demo_order
  belongs_to :catalog_product

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }

  after_create :decrement_stock
  before_destroy :increment_stock

  private

  def decrement_stock
    catalog_product.decrement!(:stock_quantity, quantity)
    catalog_product.sync_stock_status!
  end

  def increment_stock
    catalog_product.increment!(:stock_quantity, quantity)
    catalog_product.sync_stock_status!
  end
end
