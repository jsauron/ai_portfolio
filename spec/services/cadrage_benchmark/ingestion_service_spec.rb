# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::IngestionService do
  let!(:oro) { create(:benchmark_solution, name: "OroCommerce", slug: "orocommerce") }
  let(:tmp_dir) { Rails.root.join("tmp") }
  let(:path) { tmp_dir.join("rag_ingest_#{SecureRandom.hex(6)}.md") }

  let(:markdown) do
    <<~MD
      ---
      title: Spec ingest doc
      source_type: internal_note
      solution_name: OroCommerce
      ---
      ## B2B

      OroCommerce gère les devis B2B et l’intégration ERP. Phrase répétée pour le volume.
      #{"OroCommerce et PIM Akeneo. " * 80}
    MD
  end

  before do
    File.write(path, markdown)
    allow(GithubModelsClient).to receive(:embed_batch) do |inputs:|
      Array.new(inputs.size) { Array.new(1536, 0.02) }
    end
  end

  after do
    File.delete(path) if File.exist?(path)
  end

  it "ingère un markdown → document + chunks" do
    expect do
      described_class.call(source: path.to_s)
    end.to change(BenchmarkDocument, :count).by(1)
      .and change(BenchmarkChunk, :count).by_at_least(1)

    doc = BenchmarkDocument.order(:created_at).last
    expect(doc.title).to eq("Spec ingest doc")
    expect(doc.benchmark_solution).to eq(oro)
  end

  it "idempotence : même fichier deux fois → pas de doublon" do
    described_class.call(source: path.to_s)
    n_docs = BenchmarkDocument.count
    n_chunks = BenchmarkChunk.count

    expect(described_class.call(source: path.to_s)).to be_nil
    expect(BenchmarkDocument.count).to eq(n_docs)
    expect(BenchmarkChunk.count).to eq(n_chunks)
  end

  it "force: true réindexe (remplace document existant)" do
    described_class.call(source: path.to_s)
    first_id = BenchmarkDocument.order(:created_at).last.id

    described_class.call(source: path.to_s, force: true)
    expect(BenchmarkDocument.find_by(id: first_id)).to be_nil
    expect(BenchmarkDocument.where(title: "Spec ingest doc").count).to eq(1)
  end

  it "remplace l'ancienne version d'une même URL officielle" do
    url = "https://example.com/orocommerce-doc"
    old_doc = create(
      :benchmark_document,
      title: "Ancienne doc",
      source_type: "vendor_doc",
      source_url: url,
      content_hash: "old-hash",
      benchmark_solution: oro
    )
    create(:benchmark_chunk, benchmark_document: old_doc)

    allow_any_instance_of(described_class).to receive(:fetch_url).and_return(
      "Nouvelle documentation officielle OroCommerce sur les API, ERP et PIM. " * 90
    )

    expect do
      described_class.call(
        source: url,
        title: "OroCommerce official doc",
        source_type: "vendor_doc",
        solution_name: "OroCommerce",
        replace_source_url: true
      )
    end.to change(BenchmarkDocument, :count).by(0)

    expect(BenchmarkDocument.find_by(id: old_doc.id)).to be_nil
    expect(BenchmarkDocument.find_by(source_url: url).title).to eq("OroCommerce official doc")
  end
end
