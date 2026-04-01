# frozen_string_literal: true

# Benchmark optionnel RAG vs scoring legacy.
# Usage : bin/rails runner benchmarks/rag_benchmark.rb
#
# Requiert DB indexée (chunks + embeddings) et GITHUB_TOKEN pour le chemin RAG complet.

QUERIES = 20.times.map do |i|
  {
    secteur: %w[textile industrie btp pharma food tech].sample,
    budget: %w[small mid large enterprise].sample,
    budget_band: [ 2, 3, 4, 5 ].sample,
    besoins: [ "EDI / Commandes automatiques", "Devis en ligne", "Catalogue B2B enrichi" ].sample(i % 3 + 1),
    stack: {
      erp: %w[sage_x3 sap oracle microsoft custom none].sample,
      crm: %w[salesforce hubspot microsoft custom none].sample,
      pim_planned: i.even?
    },
    weights: {
      b2b_native: 20,
      pim_ecosystem: 20,
      erp_integration: 20,
      time_to_market: 20,
      tco: 20
    }
  }
end.freeze

def measure_ms
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  yield
  ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round(1)
end

rows = []
rag_ok = ENV["GITHUB_TOKEN"].present? || ENV["OPENAI_API_KEY"].present?

QUERIES.each_with_index do |payload, idx|
  legacy = nil
  legacy_time = measure_ms { legacy = FramingBenchmarkService.analyze(payload) }

  retrieval_ctx = {
    secteur: payload[:secteur],
    erp: payload.dig(:stack, :erp),
    crm: payload.dig(:stack, :crm),
    budget: payload[:budget],
    besoins: Array(payload[:besoins])
  }

  embed_ms = retrieval_ms = scoring_ms = total_rag_ms = nil
  rag = nil

  if rag_ok
    embed_ms = measure_ms do
      q = CadrageBenchmark::RetrievalService.send(:new, retrieval_ctx, limit: 25, filters: {}).send(:build_query_text)
      GithubModelsClient.new.embed(input: q)
    end

    retrieval_ms = measure_ms do
      CadrageBenchmark::RetrievalService.call(retrieval_ctx, limit: 25, filters: {})
    end

    total_rag_ms = measure_ms do
      rag = CadrageBenchmark::RagOrchestratorService.call(payload)
    end

    scoring_ms = [ total_rag_ms - retrieval_ms - embed_ms, 0.0 ].max.round(1)
  end

  top_legacy = legacy[:scores].max_by { |_, v| v }&.first
  top_rag = rag&.dig(:scores)&.max_by { |_, v| v }&.first

  rows << {
    i: idx + 1,
    embed_ms: embed_ms,
    retrieval_ms: retrieval_ms,
    scoring_ms: scoring_ms,
    total_rag_ms: total_rag_ms,
    legacy_ms: legacy_time,
    top_legacy: top_legacy,
    top_rag: top_rag,
    same_winner: top_legacy && top_rag ? (top_legacy == top_rag) : nil
  }
end

puts "\n#{'─' * 100}"
puts format("%-4s %10s %12s %12s %12s %12s %20s %20s %5s", "#", "embed_ms", "retrieval_ms", "scoring* ms", "total_rag_ms", "legacy_ms", "top legacy", "top RAG", "match")
puts "─" * 100
rows.each do |r|
  puts format(
    "%-4s %10s %12s %12s %12s %12s %20s %20s %5s",
    r[:i],
    r[:embed_ms] || "—",
    r[:retrieval_ms] || "—",
    r[:scoring_ms] || "—",
    r[:total_rag_ms] || "—",
    r[:legacy_ms],
    r[:top_legacy].to_s.truncate(20),
    (r[:top_rag] || "—").to_s.truncate(20),
    r[:same_winner].nil? ? "—" : (r[:same_winner] ? "oui" : "non")
  )
end
puts "─" * 100
puts "* scoring* = max(0, total_rag − retrieval − embed) — approximation du coût LLM + agrégation."
puts "RAG désactivé (pas de token) : colonnes RAG affichent —\n\n"
