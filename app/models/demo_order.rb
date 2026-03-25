class DemoOrder < ApplicationRecord
  has_many :demo_order_items, dependent: :destroy
  has_many :catalog_products, through: :demo_order_items

  validates :order_number, presence: true, uniqueness: true
  validates :status, presence: true

  before_validation :generate_order_number, on: :create

  def line_items_summary
    demo_order_items.includes(:catalog_product).map do |li|
      "#{li.catalog_product.sku} × #{li.quantity}"
    end.join(", ")
  end

  private

  def generate_order_number
    return if order_number.present?

    loop do
      self.order_number = format("ORD-%<y>d-%<n>04d", y: Time.current.year, n: rand(1000..9999))
      break unless DemoOrder.exists?(order_number: order_number)
    end
  end
end
