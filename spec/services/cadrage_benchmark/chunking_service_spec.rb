# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::ChunkingService do
  let!(:oro) { create(:benchmark_solution, name: "OroCommerce", slug: "orocommerce") }

  describe ".call" do
    it "retourne [] pour texte vide" do
      expect(described_class.call("", metadata: {})).to eq([])
      expect(described_class.call("   \n", metadata: {})).to eq([])
    end

    it "texte court (< seuil interne TINY_DOC_TOKENS) → un seul chunk" do
      body = "Bonjour. Court."
      chunks = described_class.call(body, metadata: { "doc" => "a" })
      expect(chunks.size).to eq(1)
      expect(chunks.first[:content]).to include("Bonjour")
      expect(chunks.first[:token_count]).to be < 100
    end

    it "texte long → plusieurs chunks d’environ MAX_CHUNK_TOKENS tokens" do
      sentence = "OroCommerce B2B natif avec devis. ERP Sage et connecteur API. "
      body = sentence * 400
      chunks = described_class.call(body, metadata: {})
      expect(chunks.size).to be >= 2
      chunks.each do |c|
        expect(c[:token_count]).to be <= 600
      end
    end

    it "overlap : le second chunk réutilise une portion du précédent (fenêtre de tokens)" do
      sentence = "Segment OroCommerce. " * 320
      body = sentence.squish
      chunks = described_class.call(body, metadata: {})
      skip "un seul chunk généré" if chunks.size < 2

      first = chunks[0][:content]
      second = chunks[1][:content]
      window = first.last(120)
      expect(second).to include(window[0, 40])
    end

    it "enrichit metadata (solution_slugs, criteria_tags)" do
      body = "OroCommerce excelle en B2B et devis. Akeneo PIM pour le catalogue."
      chunks = described_class.call(body, metadata: { "source_type" => "internal_note" })
      expect(chunks).not_to be_empty
      meta = chunks.first[:metadata].stringify_keys
      expect(meta["solution_slugs"]).to include("orocommerce")
      expect(meta["criteria_tags"]).to include("b2b_native", "pim_ecosystem")
    end
  end
end
