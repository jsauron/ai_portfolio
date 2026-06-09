# frozen_string_literal: true

class FramingController < ApplicationController
  def show
  end

  def analyze
    return unless verify_turnstile_json!

    payload = benchmark_payload_params
    result =
      if ENV["USE_RAG_BENCHMARK"] == "true"
        CadrageBenchmark::RagOrchestratorService.call(payload)
      else
        FramingBenchmarkService.analyze(payload)
      end
    render json: result
  rescue LlmUsageLimiter::LimitExceeded => e
    Rails.logger.warn("[Framing] Limite OpenAI locale: #{e.message}")
    render json: { error: "openai_rate_limited", detail: e.message }, status: :too_many_requests
  rescue StandardError => e
    Rails.logger.error("[Framing] #{e.class}: #{e.message}")
    render json: { error: "Analyse indisponible.", detail: (Rails.env.development? ? e.message : nil) }, status: :internal_server_error
  end

  def benchmark_reco
    return unless verify_turnstile_json!

    if ENV["USE_RAG_BENCHMARK"] == "true"
      full = CadrageBenchmark::RagOrchestratorService.call(benchmark_reco_as_analyze_payload)
      render json: { title: full[:reco_title], text: full[:reco] }
      return
    end

    unless github_models_configured?
      render json: { error: "llm_unavailable" }, status: :service_unavailable
      return
    end

    ctx = benchmark_reco_context_params
    result = CadrageBenchmarkRecoService.call(ctx)
    render json: result
  rescue LlmUsageLimiter::LimitExceeded => e
    Rails.logger.warn("[Framing#benchmark_reco] Limite OpenAI locale: #{e.message}")
    render json: { error: "openai_rate_limited", detail: e.message }, status: :too_many_requests
  rescue StandardError => e
    Rails.logger.error("[Framing#benchmark_reco] #{e.class}: #{e.message}")
    render json: { error: "reco_unavailable", detail: (Rails.env.development? ? e.message : nil) }, status: :internal_server_error
  end

  private

  def github_models_configured?
    GithubModelsClient.configured?
  end

  def benchmark_reco_context_params
    src = params.key?(:context) ? params.require(:context) : params
    src.permit(
      :secteur, :ca, :pctDigital, :nbComptes,
      :erp, :crm, :budget, :currentPlatform, :pim,
      besoins: [],
      scores: %i[name totalScore],
      weights: %i[b2b_native pim_ecosystem erp_integration time_to_market tco]
    ).to_h.with_indifferent_access
  end

  def benchmark_reco_as_analyze_payload
    ctx = benchmark_reco_context_params
    {
      secteur: ctx[:secteur],
      besoins: ctx[:besoins],
      budget: ctx[:budget],
      budget_band: infer_budget_band(ctx[:budget]),
      weights: ctx[:weights].presence || {},
      stack: {
        erp: ctx[:erp],
        crm: ctx[:crm],
        pim_planned: pim_planned_from_chip(ctx[:pim])
      }
    }.with_indifferent_access
  end

  def pim_planned_from_chip(pim)
    s = pim.to_s.downcase.strip
    return false if s.blank? || s == "none" || s == "non" || s == "aucun"

    true
  end

  def infer_budget_band(budget)
    b = budget.to_s.downcase
    return 2 if b.match?(/petit|faible|small|bas|modeste/)
    return 4 if b.match?(/grand|élevé|large|haut|important/)

    3
  end

  def benchmark_payload_params
    src = params.key?(:benchmark) ? params.require(:benchmark) : params
    src.permit(
      :budget_band, :budget, :secteur, :source_type, :solution_slug,
      :ca, :pctDigital, :nbComptes, :currentPlatform,
      besoins: [],
      weights: %i[b2b_native pim_ecosystem erp_integration time_to_market tco],
      stack: %i[erp crm pim_planned]
    ).to_h.with_indifferent_access
  end
end
