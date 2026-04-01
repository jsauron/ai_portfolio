# frozen_string_literal: true

module CadrageBenchmark
  # Pipeline complet : retrieval → candidats → scoring LLM → totaux → recommandation.
  class RagOrchestratorService
    class << self
      def call(payload)
        new(payload).call
      end

      def github_models_configured?
        ENV["GITHUB_TOKEN"].present? || ENV["OPENAI_API_KEY"].present?
      end
    end

    def initialize(payload)
      @payload = payload.is_a?(Hash) ? payload.with_indifferent_access : {}.with_indifferent_access
    end

    def call
      unless self.class.github_models_configured?
        return legacy_with_fallback_tag
      end

      run_rag
    rescue GithubModelsClient::JsonParseError => e
      Rails.logger.warn("[RagOrchestratorService] JSON LLM: #{e.message}")
      legacy_with_fallback_tag
    rescue StandardError => e
      Rails.logger.error("[RagOrchestratorService] #{e.class}: #{e.message}")
      legacy_with_fallback_tag
    end

    private

    def run_rag
      weights = FramingBenchmarkService.normalized_weights_from_payload(@payload)
      filters = retrieval_filters
      chunks = RetrievalService.call(retrieval_context, limit: 25, filters: filters)

      if chunks.empty?
        Rails.logger.info("[RagOrchestratorService] 0 chunks → fallback déterministe")
        return legacy_with_fallback_tag
      end

      solutions = CandidateDiscoveryService.call(chunks)
      if solutions.empty?
        Rails.logger.info("[RagOrchestratorService] 0 solutions → fallback déterministe")
        return legacy_with_fallback_tag
      end

      scoring = RagScoringService.call(
        solutions: solutions,
        chunks: chunks,
        context: @payload,
        weights: weights
      )

      matrix = scoring[:matrix]
      fb = FramingBenchmarkService.new(@payload)
      adjusted = fb.send(:apply_contextual_adjustments, matrix)
      totals = FramingBenchmarkService.compute_weighted_totals(adjusted, weights)
      ranked = totals.sort_by { |_, v| -v }

      reco = RecommendationService.call(
        ranked_solutions: ranked,
        context: @payload,
        scoring_detail: scoring[:detail]
      )

      {
        scores: ranked.to_h { |name, score| [ name, score.round(2) ] },
        detail: scoring[:detail],
        weights: weights,
        reco: reco[:text],
        reco_title: reco[:title],
        source: "rag+llm",
        citations: build_citations(chunks)
      }
    end

    def retrieval_context
      {
        secteur: @payload[:secteur],
        erp: @payload.dig(:stack, :erp),
        crm: @payload.dig(:stack, :crm),
        budget: @payload[:budget].presence || @payload[:budget_band],
        besoins: @payload[:besoins],
        criteria_list: nil
      }
    end

    def retrieval_filters
      {
        source_type: @payload[:source_type],
        solution_slug: @payload[:solution_slug]
      }.compact
    end

    def build_citations(chunks)
      seen = {}
      out = []
      chunks.each do |c|
        doc = c.benchmark_document
        next unless doc
        next if seen[doc.id]

        seen[doc.id] = true
        out << {
          doc_title: doc.title,
          source_url: doc.source_url,
          excerpt: c.content.to_s.truncate(280)
        }
        break if out.size >= 12
      end
      out
    end

    def legacy_with_fallback_tag
      base = FramingBenchmarkService.analyze(@payload.to_h)
      base[:source] = "deterministic_fallback"
      base[:reco_title] = nil unless base.key?(:reco_title)
      base[:citations] = [] unless base.key?(:citations)
      base
    end
  end
end
