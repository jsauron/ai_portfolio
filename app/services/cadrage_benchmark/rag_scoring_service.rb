# frozen_string_literal: true

require "tiktoken_ruby"

module CadrageBenchmark
  # Scoring critère par critère via LLM à partir des extraits RAG + post-traitements (BASE_MATRIX, clamp).
  class RagScoringService
    MAX_CHUNKS_PER_SOLUTION = 5
    MAX_TOKENS_PER_CHUNK = 400

    SYSTEM_ANALYST = <<~TXT.squish
      Tu es un analyste e-commerce B2B senior. On te fournit des extraits de documents (sources réelles)
      et un profil client. Tu dois scorer chaque solution sur chaque critère.
      RÈGLES :
      - Score de 1 (faible) à 5 (excellent) pour chaque critère
      - Base tes scores UNIQUEMENT sur les extraits fournis
      - Si aucun extrait ne couvre un critère pour une solution, score = null
      - Chaque score doit avoir une justification d'une phrase citant la source
      - Réponds UNIQUEMENT en JSON valide, aucun texte avant ou après
    TXT

    class << self
      def call(solutions:, chunks:, context:, weights:)
        new(solutions: solutions, chunks: chunks, context: context, weights: weights).call
      end
    end

    def initialize(solutions:, chunks:, context:, weights:)
      @solutions = Array(solutions)
      @chunks = Array(chunks)
      @context = context.is_a?(Hash) ? context.with_indifferent_access : {}.with_indifferent_access
      @weights = weights.is_a?(Hash) ? weights : {}
    end

    def call
      model = ENV.fetch("GITHUB_MODELS_LLM_STRONG", "openai/gpt-4.1")
      user_prompt = build_user_prompt
      parsed =
        GithubModelsClient.chat_json(
          messages: [
            { role: "user", content: "#{SYSTEM_ANALYST}\n\n---\n#{user_prompt}" }
          ],
          model: model,
          max_tokens: 8_000,
          temperature: 0.15
        )
      merge_and_post_process(parsed)
    end

    private

    def build_user_prompt
      criteria_lines = FramingBenchmarkService::CRITERIA.map { |k, label| "- #{k}: #{label}" }.join("\n")
      client_blob = <<~CTX.strip
        Secteur: #{@context[:secteur].presence || 'non précisé'}
        ERP: #{@context.dig(:stack, :erp).presence || 'non précisé'}
        CRM: #{@context.dig(:stack, :crm).presence || 'non précisé'}
        Budget / bande: #{@context[:budget].presence || @context[:budget_band].presence || 'non précisé'}
        Besoins: #{Array(@context[:besoins]).join(', ').presence || 'non précisés'}
        Pondération (indicative): #{@weights.inspect}
      CTX

      extracts = @solutions.map do |sol|
        label = "#{sol.name} (slug: #{sol.slug})"
        body = chunks_blob_for(sol)
        "### #{label}\n#{body}"
      end.join("\n\n")

      json_shape = expected_json_shape_example

      <<~PROMPT.strip
        Profil client :
        #{client_blob}

        Critères (clés exactes à utiliser dans le JSON) :
        #{criteria_lines}

        Extraits par solution :
        #{extracts}

        Réponds avec un JSON de la forme suivante (une entrée par solution listée ci-dessus, mêmes noms et slugs) :
        #{json_shape}
      PROMPT
    end

    def expected_json_shape_example
      <<~JSON.strip
        {
          "solutions": [
            {
              "name": "OroCommerce",
              "slug": "orocommerce",
              "scores": {
                "b2b_native": { "score": 5, "reason": "…", "source_doc": "…" },
                "pim_ecosystem": { "score": 4, "reason": "…", "source_doc": "…" },
                "erp_integration": { "score": null, "reason": "Pas de données", "source_doc": null },
                "time_to_market": { "score": 3, "reason": "…", "source_doc": "…" },
                "tco": { "score": null, "reason": "Pas de données", "source_doc": null }
              }
            }
          ]
        }
      JSON
    end

    def chunks_blob_for(solution)
      relevant = chunks_for_solution(solution)
      if relevant.empty?
        "(Aucun extrait RAG pour cette solution — mets score null pour chaque critère avec reason \"Pas de données\".)"
      else
        relevant.map.with_index(1) do |chunk, i|
          doc = chunk.benchmark_document
          title = doc&.title.presence || "Document ##{doc&.id}"
          dist = chunk.neighbor_distance
          dist_s = dist ? format("%.3f", dist) : "n/a"
          text = truncate_to_tokens(chunk.content.to_s, MAX_TOKENS_PER_CHUNK)
          "[#{i}] doc=#{title} distance=#{dist_s}\n#{text}"
        end.join("\n---\n")
      end
    end

    def chunks_for_solution(solution)
      slug = solution.slug.to_s
      matched =
        @chunks.select do |c|
          Array(c.metadata&.dig("solution_slugs")).map(&:to_s).include?(slug) ||
            c.benchmark_document&.benchmark_solution_id == solution.id
        end
      matched.sort_by { |c| c.neighbor_distance.nil? ? 1.0 : c.neighbor_distance.to_f }.first(MAX_CHUNKS_PER_SOLUTION)
    end

    def truncate_to_tokens(text, max_tokens)
      return text if text.blank?

      enc = Tiktoken.get_encoding("cl100k_base")
      ids = enc.encode(text)
      return text if ids.length <= max_tokens

      enc.decode(ids.first(max_tokens)) + "…"
    end

    def merge_and_post_process(parsed)
      unless parsed.is_a?(Hash)
        raise StandardError, "RAG scoring: réponse LLM non objet JSON"
      end

      rows = Array(parsed["solutions"])
      by_slug = rows.index_by { |r| r["slug"].to_s.parameterize }

      detail = {}
      matrix = {}

      @solutions.each do |sol|
        name = sol.name.to_s
        row_llm = by_slug[sol.slug.to_s] || by_slug[sol.slug.to_s.parameterize] || by_slug[name.parameterize]
        scores_llm = row_llm.is_a?(Hash) ? row_llm["scores"] : nil
        scores_llm = scores_llm.is_a?(Hash) ? scores_llm : {}

        detail[name] = {}
        matrix[name] = {}

        FramingBenchmarkService::CRITERIA.each_key do |crit|
          cell = scores_llm[crit] || scores_llm[crit.to_s]
          cell = cell.is_a?(Hash) ? cell : {}
          raw_score = cell["score"]
          reason = cell["reason"].presence || "Pas de données"
          source_doc = cell["source_doc"]

          numeric =
            if raw_score.nil?
              fallback_base_score(name, crit)
            else
              clamp_score(raw_score)
            end

          detail[name][crit] = {
            score: numeric,
            reason: reason,
            source_doc: source_doc
          }
          matrix[name][crit] = numeric
        end
      end

      { detail: detail, matrix: matrix }
    end

    def fallback_base_score(solution_name, crit)
      base = FramingBenchmarkService::BASE_MATRIX[solution_name]
      return base[crit].to_f if base&.key?(crit)

      3.0
    end

    def clamp_score(value)
      f =
        case value
        when Numeric then value.to_f
        else
          Float(value.to_s)
        end
      f = 3.0 if f.nil? || f.nan?
      [ [ f, 1.0 ].max, 5.0 ].min
    rescue ArgumentError, TypeError
      3.0
    end
  end
end
