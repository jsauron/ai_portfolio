# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::RagOrchestratorService do
  let(:payload) do
    {
      secteur: "tech",
      budget: "large",
      budget_band: 4,
      besoins: [ "EDI" ],
      stack: { erp: "sage_x3", crm: "salesforce", pim_planned: true },
      weights: {
        b2b_native: 20,
        pim_ecosystem: 20,
        erp_integration: 20,
        time_to_market: 20,
        tco: 20
      }
    }
  end

  let(:oro) { create(:benchmark_solution, name: "OroCommerce", slug: "orocommerce") }
  let(:chunk) { instance_double(BenchmarkChunk, benchmark_document: nil) }

  context "fallbacks (pas d’appel LLM sur le chemin déterministe)" do
    before do
      allow_any_instance_of(FramingBenchmarkService).to receive(:github_models_configured?).and_return(false)
    end

    it "fallback quand GITHUB_TOKEN absent" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("GITHUB_TOKEN").and_return(nil)
      allow(ENV).to receive(:[]).with("OPENAI_API_KEY").and_return(nil)

      out = described_class.call(payload)
      expect(out[:source]).to eq("deterministic_fallback")
      expect(out).to have_key(:scores)
      expect(out[:citations]).to eq([])
    end

    it "fallback quand 0 chunks" do
      allow(described_class).to receive(:github_models_configured?).and_return(true)
      allow(CadrageBenchmark::RetrievalService).to receive(:call).and_return([])

      out = described_class.call(payload)
      expect(out[:source]).to eq("deterministic_fallback")
    end

    it "fallback quand le LLM scoring lève une erreur" do
      allow(described_class).to receive(:github_models_configured?).and_return(true)
      allow(CadrageBenchmark::RetrievalService).to receive(:call).and_return([ chunk ])
      allow(CadrageBenchmark::CandidateDiscoveryService).to receive(:call).and_return([ oro ])
      allow(CadrageBenchmark::RagScoringService).to receive(:call).and_raise(StandardError, "LLM down")

      out = described_class.call(payload)
      expect(out[:source]).to eq("deterministic_fallback")
    end
  end

  it "flow complet mocké → format attendu" do
    allow(described_class).to receive(:github_models_configured?).and_return(true)
    allow(CadrageBenchmark::RetrievalService).to receive(:call).and_return([ chunk ])
    allow(CadrageBenchmark::CandidateDiscoveryService).to receive(:call).and_return([ oro ])

    matrix = {
      "OroCommerce" => FramingBenchmarkService::CRITERIA.keys.index_with { 4.0 }
    }
    detail = {
      "OroCommerce" => FramingBenchmarkService::CRITERIA.keys.index_with do |k|
        { score: 4.0, reason: "test #{k}", source_doc: "Doc" }
      end
    }
    allow(CadrageBenchmark::RagScoringService).to receive(:call).and_return(detail: detail, matrix: matrix)

    allow(CadrageBenchmark::RecommendationService).to receive(:call).and_return(
      title: "Titre reco",
      text: "Texte reco"
    )

    doc = instance_double(BenchmarkDocument, id: 1, title: "Source A", source_url: "https://ex.test")
    allow(chunk).to receive(:benchmark_document).and_return(doc)
    allow(chunk).to receive(:content).and_return("extrait")

    out = described_class.call(payload)
    expect(out[:source]).to eq("rag+llm")
    expect(out[:reco]).to eq("Texte reco")
    expect(out[:reco_title]).to eq("Titre reco")
    expect(out[:scores]).to have_key("OroCommerce")
    expect(out[:citations]).not_to be_empty
  end
end
