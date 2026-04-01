# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::RagScoringService do
  let(:oro) { create(:benchmark_solution, name: "OroCommerce", slug: "orocommerce") }
  let(:weights) { FramingBenchmarkService.normalized_weights_from_payload({}) }
  let(:context) { { stack: { erp: "sage" }, secteur: "tech" }.with_indifferent_access }

  def llm_payload(null_erp: true, high_score: false)
    scores = {
      "b2b_native" => { "score" => 4, "reason" => "Doc cite B2B.", "source_doc" => "T1" },
      "pim_ecosystem" => { "score" => nil, "reason" => "Pas de données", "source_doc" => nil },
      "erp_integration" => null_erp ? { "score" => nil, "reason" => "N/A", "source_doc" => nil } : { "score" => 3, "reason" => "ok", "source_doc" => "T2" },
      "time_to_market" => { "score" => 3, "reason" => "ok", "source_doc" => "T3" },
      "tco" => { "score" => high_score ? 99 : 2, "reason" => "x", "source_doc" => "T4" }
    }
    { "solutions" => [ { "name" => "OroCommerce", "slug" => "orocommerce", "scores" => scores } ] }
  end

  it "parse le JSON LLM et produit detail + matrix" do
    allow(GithubModelsClient).to receive(:chat_json).and_return(llm_payload(null_erp: false))

    out = described_class.call(solutions: [ oro ], chunks: [], context: context, weights: weights)
    expect(out[:matrix]["OroCommerce"]["b2b_native"]).to eq(4.0)
    expect(out[:detail]["OroCommerce"]["b2b_native"][:reason]).to include("Doc")
  end

  it "fallback BASE_MATRIX pour scores null" do
    allow(GithubModelsClient).to receive(:chat_json).and_return(llm_payload(null_erp: true))

    out = described_class.call(solutions: [ oro ], chunks: [], context: context, weights: weights)
    base = FramingBenchmarkService::BASE_MATRIX["OroCommerce"]["erp_integration"]
    expect(out[:matrix]["OroCommerce"]["erp_integration"]).to eq(base.to_f)
  end

  it "clamp les scores entre 1 et 5" do
    allow(GithubModelsClient).to receive(:chat_json).and_return(llm_payload(null_erp: false, high_score: true))

    out = described_class.call(solutions: [ oro ], chunks: [], context: context, weights: weights)
    expect(out[:matrix]["OroCommerce"]["tco"]).to eq(5.0)
  end
end
