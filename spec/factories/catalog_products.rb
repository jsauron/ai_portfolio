# frozen_string_literal: true

FactoryBot.define do
  factory :catalog_product do
    sku { nil }
    name { Faker::Commerce.product_name }
    category { %w[Chaussures Textile Accessoires].sample }
    price_cents { Faker::Number.between(from: 1999, to: 25999) }
    stock_quantity { Faker::Number.between(from: 5, to: 50) }
    style_tags { Faker::Lorem.words(number: 3).join(", ") }
    week_revenue_cents { Faker::Number.between(from: 0, to: 100_000) }
    week_units { Faker::Number.between(from: 0, to: 50) }
    conversion_rate { Faker::Number.between(from: 0.01, to: 0.10).round(3) }

    trait :rupture do
      stock_quantity { 0 }
    end

    trait :low_stock do
      stock_quantity { Faker::Number.between(from: 1, to: 4) }
    end

    trait :running do
      category { "Chaussures" }
      style_tags { "running, trail" }
    end
  end
end
