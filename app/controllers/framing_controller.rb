# frozen_string_literal: true

class FramingController < ApplicationController
  def show
  end

  def analyze
    payload = benchmark_payload_params
    result = FramingBenchmarkService.analyze(payload)
    render json: result
  rescue StandardError => e
    Rails.logger.error("[Framing] #{e.class}: #{e.message}")
    render json: { error: "Analyse indisponible.", detail: (Rails.env.development? ? e.message : nil) }, status: :internal_server_error
  end

  def benchmark_reco
    unless ENV["ANTHROPIC_API_KEY"].present?
      render json: { error: "llm_unavailable" }, status: :service_unavailable
      return
    end

    ctx = benchmark_reco_context_params
    result = CadrageBenchmarkRecoService.call(ctx)
    render json: result
  rescue StandardError => e
    Rails.logger.error("[Framing#benchmark_reco] #{e.class}: #{e.message}")
    render json: { error: "reco_unavailable", detail: (Rails.env.development? ? e.message : nil) }, status: :internal_server_error
  end

  private

  def benchmark_reco_context_params
    src = params.key?(:context) ? params.require(:context) : params
    src.permit(
      :secteur, :ca, :pctDigital, :nbComptes,
      :erp, :crm, :budget, :currentPlatform, :pim,
      besoins: [],
      scores: %i[name totalScore]
    ).to_h.with_indifferent_access
  end

  def benchmark_payload_params
    src = params.key?(:benchmark) ? params.require(:benchmark) : params
    src.permit(
      :budget_band,
      weights: %i[b2b_native pim_ecosystem erp_integration time_to_market tco],
      stack: %i[erp crm pim_planned]
    ).to_h.with_indifferent_access
  end
end
