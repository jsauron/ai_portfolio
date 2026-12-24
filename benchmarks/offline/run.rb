# frozen_string_literal: true

abort "Use RAILS_ENV=test bin/rails runner benchmarks/offline/run.rb" unless Rails.env.test?

require "webmock"
require "rspec/mocks/standalone"
require_relative "evaluation"

WebMock.enable!
WebMock.disable_net_connect!

module OfflineRag
  class Experiment
    include RSpec::Mocks::ExampleMethods

    def initialize
      @corpus = Corpus.new
      @encoder = LocalEncoder.new(@corpus.documents.values)
    end

    def run
      allow(GithubModelsClient).to receive(:new).and_return(@encoder)
      ActiveRecord::Base.transaction do
        seed_temporary_tables
        retrieve(@corpus.questions.first[1]) # warm up the Rails classes
        variants = { default: nil, without_criteria: "—" }.transform_values do |criteria|
          rows = @corpus.questions.map { |id, question, expected| evaluate(id, question, expected, criteria) }
          raise "Empty retrieval" if rows.all? { |row| row[:ranked].empty? }

          { summary: Metrics.summary(rows), cases: rows }
        end

        puts JSON.pretty_generate(
          encoder: "TF-IDF", answer: "first extract", remote_tokens: 0, api_cost_usd: 0,
          ruby: RUBY_VERSION, rails: Rails.version, postgresql: connection.select_value("SHOW server_version"),
          pgvector: connection.select_value("SELECT extversion FROM pg_extension WHERE extname = 'vector'"),
          variants: variants
        )
        raise ActiveRecord::Rollback
      end
    end

    private

    def connection
      ActiveRecord::Base.connection
    end

    def seed_temporary_tables
      # No writes to application tables or sequences, even when test fixtures exist.
      %w[benchmark_documents benchmark_chunks].each do |table|
        connection.execute("CREATE TEMP TABLE #{table} (LIKE public.#{table} INCLUDING DEFAULTS) ON COMMIT DROP")
        connection.execute("ALTER TABLE pg_temp.#{table} ADD PRIMARY KEY (id)")
      end
      @corpus.documents.each_with_index do |(key, text), i|
        id = i + 1
        BenchmarkDocument.create!(id: id, title: key, source_type: "internal_note", content_hash: key)
        BenchmarkChunk.create!(id: id, benchmark_document_id: id, content: text, embedding: @encoder.embed(input: text))
      end
    end

    def retrieve(question, criteria = nil)
      CadrageBenchmark::RetrievalService.call({ besoins: [ question ], criteria_list: criteria }).first(Metrics::K)
    end

    def evaluate(id, question, expected, criteria)
      start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      chunks = retrieve(question, criteria)
      ranked = chunks.map { |chunk| chunk.benchmark_document.title }
      answer = { id: ranked.first, text: chunks.first.content } if chunks.any?
      elapsed = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - start) * 1000
      metrics = Metrics.measure(expected, ranked, answer, @corpus.documents)
      { id: id, expected: expected, ranked: ranked, ms: elapsed.round(3), metrics: metrics }
    end
  end
end

OfflineRag::Experiment.new.run
