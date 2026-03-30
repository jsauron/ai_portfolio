# frozen_string_literal: true

FactoryBot.define do
  factory :demo_order_item do
    demo_order
    catalog_product
    quantity { Faker::Number.between(from: 1, to: 3) }
  end
end
