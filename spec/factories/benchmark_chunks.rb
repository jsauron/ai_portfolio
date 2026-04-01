# frozen_string_literal: true

FactoryBot.define do
  factory :benchmark_chunk do
    association :benchmark_document
    sequence(:chunk_index)
    content { "OroCommerce B2B natif. Devis et RFQ intégrés. ERP Sage connecteur. " * 4 }
    token_count { 40 }
    metadata { {} }

    after(:build) do |chunk|
      slug = chunk.benchmark_document&.benchmark_solution&.slug
      chunk.metadata = {
        "solution_slugs" => [ slug ].compact,
        "criteria_tags" => %w[b2b_native erp_integration]
      }
    end
    embedding { Array.new(1536, 0.01) }
  end
end
