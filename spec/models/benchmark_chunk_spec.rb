# frozen_string_literal: true

require "rails_helper"

RSpec.describe BenchmarkChunk, type: :model do
  describe ".nearest_to" do
    it "enchaîne nearest_neighbors cosine + limit" do
      vector = Array.new(1536, 0.01)
      chain = double("chain")
      allow(chain).to receive(:limit).with(7).and_return("scoped")

      expect(BenchmarkChunk).to receive(:nearest_neighbors).with(
        :embedding,
        vector,
        distance: "cosine"
      ).and_return(chain)

      expect(BenchmarkChunk.nearest_to(vector, 7)).to eq("scoped")
    end
  end

  describe ".by_solution_slug" do
    it "filtre sur metadata solution_slugs" do
      sol = create(:benchmark_solution, slug: "shopify-plus")
      doc = create(:benchmark_document, benchmark_solution: sol)
      match = create(:benchmark_chunk, benchmark_document: doc, metadata: { "solution_slugs" => [ "shopify-plus" ] })
      _other = create(:benchmark_chunk, metadata: { "solution_slugs" => [ "orocommerce" ] })

      expect(described_class.by_solution_slug("shopify-plus")).to contain_exactly(match)
    end
  end
end
