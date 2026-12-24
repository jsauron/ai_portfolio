# frozen_string_literal: true

require "test_helper"
require_relative "../../benchmarks/offline/evaluation"

class OfflineRagTest < ActiveSupport::TestCase
  def setup
    @docs = { "a" => "stock", "b" => "retour", "c" => "client", "d" => "budget" }
  end

  test "les annotations pointent vers les documents du jeu fixe" do
    corpus = OfflineRag::Corpus.new
    assert_equal 36, corpus.questions.size
    assert_equal 18, corpus.documents.size
  end

  test "un extrait exact peut être hors sujet et une seconde source pertinente arriver trop tard" do
    result = OfflineRag::Metrics.measure(%w[b d], %w[a b c d], { id: "a", text: "stock" }, @docs)
    assert_equal 0.5, result[:recall_at_3]
    assert_in_delta 1 / 3.0, result[:precision_at_3]
    assert_equal 0.5, result[:reciprocal_rank_at_3]
    assert_equal 0, result[:relevant]
    assert_equal 1, result[:faithful]
    assert_equal 1, result[:citation_correct]
  end

  test "une mauvaise attribution ou un texte inventé ne valide pas la citation" do
    wrong = OfflineRag::Metrics.measure(%w[b], %w[b], { id: "b", text: "stock" }, @docs)
    assert_equal 1, wrong[:faithful]
    assert_equal 0, wrong[:citation_correct]
    invented = OfflineRag::Metrics.measure(%w[b], %w[b], { id: "b", text: "jamais vu" }, @docs)
    assert_equal 0, invented[:faithful]
    assert_equal 0, invented[:citation_correct]
  end

  test "l’abstention pénalise la pertinence et sort du dénominateur des citations" do
    empty = OfflineRag::Metrics.measure(%w[a], [], nil, @docs)
    assert_equal 0, empty[:relevant]
    assert_equal 0, empty[:reciprocal_rank_at_3]
    hit = OfflineRag::Metrics.measure(%w[a], %w[a], { id: "a", text: "stock" }, @docs)
    mean = OfflineRag::Metrics.summary([ { metrics: empty, ms: 1 }, { metrics: hit, ms: 5 } ])
    assert_equal 0.5, mean[:answered]
    assert_equal 1, mean[:citation_correct]
    assert_equal 1, mean[:p50_ms]
    assert_equal 5, mean[:p95_ms]
  end
end
