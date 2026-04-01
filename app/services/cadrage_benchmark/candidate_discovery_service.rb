# frozen_string_literal: true

module CadrageBenchmark
  # Déduit la liste de solutions à scorer à partir des chunks RAG + garde-fous catalogue.
  class CandidateDiscoveryService
    MAX_SOLUTIONS = 8
    DEFAULT_SLUGS = %w[orocommerce bigcommerce-b2b shopify-plus adobe-commerce].freeze

    class << self
      def call(chunks)
        new(chunks).call
      end
    end

    def initialize(chunks)
      @chunks = Array(chunks)
    end

    def call
      freq = slug_frequencies
      ordered_slugs = freq.keys.sort_by { |slug| -freq[slug] }
      resolved = ordered_slugs.filter_map { |slug| resolve_slug(slug) }
      resolved.concat(default_solutions)
      resolved.uniq(&:id).first(MAX_SOLUTIONS)
    end

    private

    def slug_frequencies
      counts = Hash.new(0)
      @chunks.each do |chunk|
        Array(chunk.metadata&.dig("solution_slugs")).each do |slug|
          next if slug.blank?

          counts[slug.to_s] += 1
        end
        doc_slug = chunk.benchmark_document&.benchmark_solution&.slug
        counts[doc_slug] += 1 if doc_slug.present?
      end
      counts
    end

    def resolve_slug(slug)
      BenchmarkSolution.resolve_rag_slug(slug)
    end

    def default_solutions
      DEFAULT_SLUGS.filter_map { |slug| BenchmarkSolution.find_by(slug: slug) }
    end
  end
end
