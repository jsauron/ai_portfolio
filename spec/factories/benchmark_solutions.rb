# frozen_string_literal: true

FactoryBot.define do
  factory :benchmark_solution do
    sequence(:name) { |n| "Benchmark Solution #{n}" }
    sequence(:slug) { |n| "bench-sol-#{n}" }
    category { "b2b" }
    aliases { [] }
  end
end
