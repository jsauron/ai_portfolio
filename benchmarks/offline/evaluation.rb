# frozen_string_literal: true

require "csv"

module OfflineRag
  class Corpus
    attr_reader :documents, :questions

    def initialize
      @documents = read("documents").to_h { |row| [ row.fetch("id"), row.fetch("text") ] }
      @questions = read("questions").map do |row|
        expected = row.fetch("expected").split
        raise "Invalid annotation" unless expected.uniq == expected && expected.all? { |id| documents.key?(id) }

        [ row.fetch("id"), row.fetch("question"), expected ]
      end
    end

    private

    def read(name)
      rows = CSV.read(File.join(__dir__, "#{name}.csv"), headers: true)
      raise "Missing or duplicate ID" unless rows["id"].compact.uniq.size == rows.size
      rows
    end
  end

  # Sparse lexical baseline fitted on documents only, padded to match the pgvector column.
  class LocalEncoder
    SIZE = 1536

    def initialize(documents)
      counts = documents.flat_map { |text| terms(text).uniq }.tally
      @idf = counts.transform_values { |n| Math.log((documents.size + 1.0) / (n + 1)) + 1 }
      raise "Vocabulary exceeds vector dimension" if @idf.size >= SIZE
    end

    def embed(input:)
      counts = terms(input).tally
      vector = Array.new(SIZE, 0.0)
      @idf.each_with_index { |(term, weight), i| vector[i] = weight * counts.fetch(term, 0) }
      # A query with no known words must be orthogonal to all documents.
      vector[-1] = 1.0 if vector.all?(&:zero?)
      vector
    end

    private

    def terms(text)
      text.downcase.scan(/[[:alnum:]]{3,}/) - %w[les une des sur par pour dans aux qui est que avec son]
    end
  end

  module Metrics
    K = 3
    module_function

    def measure(expected, ranked, answer, documents)
      top = ranked.uniq.take(K)
      hits = (top & expected).size
      rank = top.index { |id| expected.include?(id) }
      {
        recall_at_3: hits.fdiv(expected.size),
        precision_at_3: hits.fdiv(K),
        reciprocal_rank_at_3: rank ? 1.0 / (rank + 1) : 0.0,
        answered: answer ? 1.0 : 0.0,
        relevant: answer && expected.include?(answer[:id]) ? 1.0 : 0.0,
        faithful: answer && (documents.value?(answer[:text]) ? 1.0 : 0.0),
        citation_correct: answer && (documents[answer[:id]] == answer[:text] && top.include?(answer[:id]) ? 1.0 : 0.0)
      }
    end

    def summary(rows)
      means = rows.first.fetch(:metrics).keys.to_h do |key|
        values = rows.filter_map { |row| row.fetch(:metrics).fetch(key) }
        [ key, (values.sum.fdiv(values.length).round(4) if values.any?) ]
      end
      times = rows.map { |row| row.fetch(:ms) }.sort
      means.merge(p50_ms: times[(times.size * 0.5).ceil - 1], p95_ms: times[(times.size * 0.95).ceil - 1])
    end
  end
end
