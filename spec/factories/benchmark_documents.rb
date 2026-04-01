# frozen_string_literal: true

FactoryBot.define do
  factory :benchmark_document do
    association :benchmark_solution
    sequence(:title) { |n| "Benchmark document #{n}" }
    source_type { "internal_note" }
    sequence(:content_hash) { |n| Digest::SHA256.hexdigest("bench-doc-#{n}-#{SecureRandom.hex(16)}") }
    metadata { {} }
  end
end
