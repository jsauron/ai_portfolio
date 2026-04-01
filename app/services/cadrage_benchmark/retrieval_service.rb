# frozen_string_literal: true

module CadrageBenchmark
  # Récupère les chunks les plus proches du contexte benchmark (embedding + pgvector).
  class RetrievalService
    MAX_COSINE_DISTANCE = 0.8

    class << self
      def call(context_hash, limit: 25, filters: {})
        new(context_hash, limit: limit, filters: filters).call
      end
    end

    def initialize(context_hash, limit:, filters:)
      @ctx = context_hash.is_a?(Hash) ? context_hash.with_indifferent_access : {}.with_indifferent_access
      @limit = limit
      @filters = filters.is_a?(Hash) ? filters.with_indifferent_access : {}.with_indifferent_access
    end

    def call
      query = build_query_text
      embedding = GithubModelsClient.new.embed(input: query)
      chunks = retrieve_filtered(embedding, @limit)
      chunks = retrieve_filtered(embedding, 40, apply_filters: false) if chunks.size < 5
      chunks
    end

    private

    def build_query_text
      besoins = Array(@ctx[:besoins]).join(", ").presence || "non précisés"
      criteria = @ctx[:criteria_list].presence || default_criteria_list
      <<~TXT.squish
        Solution e-commerce B2B pour le secteur #{@ctx[:secteur].presence || 'non précisé'}.
        ERP: #{@ctx[:erp].presence || 'non précisé'}, CRM: #{@ctx[:crm].presence || 'non précisé'}.
        Budget: #{@ctx[:budget].presence || 'non précisé'}.
        Besoins prioritaires: #{besoins}.
        Critères clés: #{criteria}.
      TXT
    end

    def default_criteria_list
      FramingBenchmarkService::CRITERIA.map { |k, v| "#{k} (#{v})" }.join(", ")
    end

    def retrieve_filtered(embedding, lim, apply_filters: true)
      rel = BenchmarkChunk.nearest_to(embedding, lim).includes(:benchmark_document)
      arr = rel.to_a
      arr = filter_by_distance(arr)
      return arr unless apply_filters

      arr = filter_by_source_type(arr, @filters[:source_type]) if @filters[:source_type].present?
      arr = filter_by_solution_slug(arr, @filters[:solution_slug]) if @filters[:solution_slug].present?
      arr
    end

    def filter_by_distance(chunks)
      chunks.select do |c|
        d = c.neighbor_distance
        d.nil? || d <= MAX_COSINE_DISTANCE
      end
    end

    def filter_by_source_type(chunks, type)
      chunks.select { |c| c.benchmark_document&.source_type == type.to_s }
    end

    def filter_by_solution_slug(chunks, slug)
      s = slug.to_s
      chunks.select do |c|
        slugs = Array(c.metadata&.dig("solution_slugs"))
        slugs.include?(s)
      end
    end
  end
end
