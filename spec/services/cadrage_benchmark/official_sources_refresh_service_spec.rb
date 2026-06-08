# frozen_string_literal: true

require "rails_helper"

RSpec.describe CadrageBenchmark::OfficialSourcesRefreshService do
  let(:config_path) { Rails.root.join("tmp", "official_sources_#{SecureRandom.hex(6)}.yml") }

  after do
    File.delete(config_path) if File.exist?(config_path)
  end

  it "ingère les sources officielles avec remplacement par URL" do
    File.write(
      config_path,
      <<~YAML
        sources:
          - title: "Shopify B2B official"
            source_type: "vendor_doc"
            solution_name: "Shopify Plus"
            source: "https://example.com/shopify-b2b"
      YAML
    )

    doc = build_stubbed(:benchmark_document, id: 42)
    expect(CadrageBenchmark::IngestionService).to receive(:call).with(
      source: "https://example.com/shopify-b2b",
      title: "Shopify B2B official",
      source_type: "vendor_doc",
      solution_name: "Shopify Plus",
      force: false,
      replace_source_url: true
    ).and_return(doc)

    results = described_class.call(config_path: config_path)

    expect(results.size).to eq(1)
    expect(results.first.status).to eq("indexed")
    expect(results.first.document_id).to eq(42)
  end

  it "isole une source en échec sans arrêter tout le refresh" do
    File.write(
      config_path,
      <<~YAML
        sources:
          - title: "Adobe B2B official"
            source: "https://example.com/adobe-b2b"
      YAML
    )

    allow(CadrageBenchmark::IngestionService).to receive(:call).and_raise("HTTP 500")

    result = described_class.call(config_path: config_path).first

    expect(result.status).to eq("failed")
    expect(result.error).to include("HTTP 500")
  end
end
