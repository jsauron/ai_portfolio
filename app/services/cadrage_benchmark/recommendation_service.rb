# frozen_string_literal: true

module CadrageBenchmark
  # Synthèse rédactionnelle légère à partir du détail de scoring RAG + classement.
  class RecommendationService
    class << self
      def call(ranked_solutions:, context:, scoring_detail:)
        new(
          ranked_solutions: ranked_solutions,
          context: context,
          scoring_detail: scoring_detail
        ).call
      end
    end

    def initialize(ranked_solutions:, context:, scoring_detail:)
      @ranked = Array(ranked_solutions)
      @ctx = context.is_a?(Hash) ? context.with_indifferent_access : {}.with_indifferent_access
      @detail = scoring_detail.is_a?(Hash) ? scoring_detail : {}
    end

    def call
      model = ENV.fetch("GITHUB_MODELS_LLM_LIGHT", "openai/gpt-4.1-mini")
      winner = @ranked.first&.first.to_s
      title = "#{winner.presence || 'Solutions'} — Recommandation pour votre profil"

      prompt = build_prompt
      text =
        GithubModelsClient.new.chat(
          messages: [ { role: "user", content: prompt } ],
          model: model,
          max_tokens: 700,
          temperature: 0.35
        ).to_s.strip

      { title: title, text: text.presence || fallback_text(winner) }
    rescue StandardError => e
      Rails.logger.warn("[CadrageBenchmark::RecommendationService] #{e.class}: #{e.message}")
      { title: title, text: fallback_text(winner) }
    end

    private

    def build_prompt
      besoins = Array(@ctx[:besoins]).join(", ").presence || "non précisés"
      ranking_lines = @ranked.first(5).map.with_index(1) do |(name, score), i|
        "#{i}. #{name} — score pondéré #{score.round(2)}"
      end.join("\n")

      detail_blob = format_scoring_detail_for_prompt

      <<~PROMPT.strip
        Tu es un consultant SI / e-commerce B2B. Rédige une synthèse en français (3 à 5 phrases) pour un COPIL ou une DSI.
        Ton professionnel, clair, sans markdown ni listes à puces.

        Contexte client :
        - Secteur : #{@ctx[:secteur].presence || 'non précisé'}
        - ERP : #{@ctx.dig(:stack, :erp).presence || 'non précisé'}, CRM : #{@ctx.dig(:stack, :crm).presence || 'non précisé'}
        - Budget : #{@ctx[:budget].presence || @ctx[:budget_band].presence || 'non précisé'}
        - Besoins prioritaires : #{besoins}

        Classement (scores pondérés) :
        #{ranking_lines}

        Détail du scoring (scores par critère avec justifications et documents sources) :
        #{detail_blob}

        Consignes :
        - Explique pourquoi la solution en tête du classement est la plus adaptée à ce profil, en t'appuyant sur les justifications ci-dessus (pas seulement sur les chiffres).
        - Mentionne explicitement au moins un nom de document source cité dans les justifications lorsque pertinent.
        - Termine par un point de vigilance concret (risque, prérequis ou effort) sur la mise en œuvre.
      PROMPT
    end

    def format_scoring_detail_for_prompt
      lines = []
      @detail.each do |sol_name, crits|
        next unless crits.is_a?(Hash)

        crits.each do |crit_key, cell|
          next unless cell.is_a?(Hash)

          reason = cell[:reason] || cell["reason"]
          src = cell[:source_doc] || cell["source_doc"]
          score = cell[:score] || cell["score"]
          lines << "- #{sol_name} / #{crit_key} : score #{score} — #{reason} (source: #{src.presence || 'n/a'})"
        end
      end
      lines.first(40).join("\n")
    end

    def fallback_text(winner)
      second = @ranked[1]&.first
      <<~TXT.squish
        Classement indicatif : en tête #{winner.presence || 'N/A'}#{second ? ", suivi de #{second}" : ''}.
        Validez le choix avec ateliers métier, intégrateur et chiffrage — les scores s'appuient sur un corpus documentaire partiel.
      TXT
    end
  end
end
