# frozen_string_literal: true

class FramingController < ApplicationController
  def show
  end

  def analyze
    payload = parse_benchmark_payload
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

    ctx = parse_benchmark_reco_context
    result = CadrageBenchmarkRecoService.call(ctx)
    render json: result
  rescue StandardError => e
    Rails.logger.error("[Framing#benchmark_reco] #{e.class}: #{e.message}")
    render json: { error: "reco_unavailable", detail: (Rails.env.development? ? e.message : nil) }, status: :internal_server_error
  end

  private

  def parse_benchmark_reco_context
    if params[:context].present?
      return params[:context].to_unsafe_h.with_indifferent_access
    end

    raw =
      if request.content_type.to_s.include?("application/json") && request.raw_post.present?
        JSON.parse(request.raw_post)
      else
        {}
      end
    (raw["context"].presence || raw).with_indifferent_access
  rescue JSON::ParserError
    {}.with_indifferent_access
  end

  def parse_benchmark_payload
    if request.content_type.to_s.include?("application/json") && request.body.present?
      data = JSON.parse(request.body.read)
      (data["benchmark"].presence || data).with_indifferent_access
    else
      src = params[:benchmark]
      src.is_a?(ActionController::Parameters) ? src.to_unsafe_h : params.to_unsafe_h
    end
  end
end
