# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::RetrievalService do
  let(:vector) { Array.new(1536, 0.04) }
  let(:doc) { create(:benchmark_document) }

  def stub_chain(chunks)
    rel = double("relation")
    allow(BenchmarkChunk).to receive(:nearest_to).with(vector, anything).and_return(rel)
    allow(rel).to receive(:includes).with(:benchmark_document).and_return(rel)
    allow(rel).to receive(:to_a).and_return(chunks)
    rel
  end

  before do
    allow(GithubModelsClient).to receive(:new).and_return(instance_double(GithubModelsClient, embed: vector))
  end

  let(:ctx) { { secteur: "industrie", erp: "sap", crm: "salesforce", budget: "large", besoins: [ "EDI" ] } }

  it "retourne les chunks les plus proches (mock embedding + relation)" do
    chunk = double(
      "chunk",
      neighbor_distance: 0.35,
      metadata: { "solution_slugs" => [ "orocommerce" ] },
      benchmark_document: doc
    )
    stub_chain([ chunk ])

    out = described_class.call(ctx, limit: 25, filters: {})
    expect(out).to eq([ chunk ])
  end

  it "filtre par distance max (cosine > 0.8 exclus)" do
    far = double("far", neighbor_distance: 0.95, metadata: {}, benchmark_document: doc)
    near = double("near", neighbor_distance: 0.5, metadata: {}, benchmark_document: doc)
    stub_chain([ far, near ])

    out = described_class.call(ctx, limit: 25, filters: {})
    expect(out).to eq([ near ])
  end

  it "fallback sans filtres si < 5 résultats après filtrage" do
    c1 = double("c1", neighbor_distance: 0.1, metadata: {}, benchmark_document: doc)
    few = [ c1 ]
    many = Array.new(6) do |i|
      double("c#{i}", neighbor_distance: 0.2 + i * 0.01, metadata: {}, benchmark_document: doc)
    end

    allow(BenchmarkChunk).to receive(:nearest_to) do |_v, lim|
      chunks = lim == 25 ? few : many
      r = double("rel_#{lim}")
      allow(r).to receive(:includes).with(:benchmark_document).and_return(r)
      allow(r).to receive(:to_a).and_return(chunks)
      r
    end

    out = described_class.call(ctx, limit: 25, filters: {})
    expect(out.size).to eq(6)
  end
end
