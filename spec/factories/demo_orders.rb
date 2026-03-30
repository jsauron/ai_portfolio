# frozen_string_literal: true

FactoryBot.define do
  factory :demo_order do
    sequence(:order_number) { |n| "ORD-#{Time.current.year}-#{format('%04d', n)}" }
    status { DemoOrder::DEFAULT_DEMO_STATUSES.sample }
    carrier { DemoOrder::KNOWN_CARRIERS.sample }
    tracking_number { nil }
    destination_city { Faker::Address.city }
    eta { Faker::Date.forward(days: 7) }

    trait :expedie do
      status { "expedie" }
    end

    trait :en_route do
      status { "en_route" }
    end

    trait :prepare do
      status { "prepare" }
    end
  end
end
