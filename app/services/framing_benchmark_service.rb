# frozen_string_literal: true

# Benchmark solutions e-commerce B2B (scoring déterministe + reco optionnelle via GitHub Models).
class FramingBenchmarkService
  SOLUTIONS = [ "OroCommerce", "BigCommerce B2B", "Shopify Plus", "Adobe Commerce" ].freeze

  # Critères (clé => libellé)
  CRITERIA = {
    "b2b_native" => "Maturité B2B native",
    "pim_ecosystem" => "Écosystème PIM / contenu",
    "erp_integration" => "Intégration ERP / middleware",
    "time_to_market" => "Time-to-market & agilité",
    "tco" => "TCO / licensing"
  }.freeze

  # Scores de base 1–5 (expertise métier démo, pas une hallucination LLM).
  BASE_MATRIX = {
    "OroCommerce" => { "b2b_native" => 5, "pim_ecosystem" => 4, "erp_integration" => 5, "time_to_market" => 3, "tco" => 4 },
    "BigCommerce B2B" => { "b2b_native" => 4, "pim_ecosystem" => 3, "erp_integration" => 4, "time_to_market" => 4, "tco" => 4 },
    "Shopify Plus" => { "b2b_native" => 3, "pim_ecosystem" => 3, "erp_integration" => 3, "time_to_market" => 5, "tco" => 3 },
    "Adobe Commerce" => { "b2b_native" => 4, "pim_ecosystem" => 4, "erp_integration" => 4, "time_to_market" => 3, "tco" => 3 }
  }.freeze

  def self.analyze(payload)
    new(payload).analyze
  end

  def self.normalized_weights_from_payload(payload)
    p = payload.is_a?(Hash) ? payload.with_indifferent_access : {}.with_indifferent_access
    raw = p[:weights].is_a?(Hash) ? p[:weights] : {}
    CRITERIA.keys.index_with do |key|
      v = raw[key].to_f
      v = 50.0 if v <= 0
      v
    end
  end

  # Totaux pondérés pour une matrice arbitraire (clés = noms de solutions, sous-clés = critères).
  def self.compute_weighted_totals(matrix, weights)
    w = weights.is_a?(Hash) ? weights : {}
    wsum = w.values.sum { |x| x.to_f }
    wsum = 1.0 if wsum <= 0

    matrix.keys.index_with do |name|
      row = matrix[name]
      next 0.0 unless row.is_a?(Hash)

      num = CRITERIA.keys.sum { |c| w[c].to_f * row[c].to_f }
      num / wsum
    end
  end

  def initialize(payload)
    @p = payload.is_a?(Hash) ? payload.with_indifferent_access : {}
  end

  def analyze
    weights = normalized_weights
    adjusted = apply_contextual_adjustments(BASE_MATRIX)
    totals = compute_totals(adjusted, weights)
    ranked = totals.sort_by { |_, v| -v }

    reco = build_reco_text(ranked, totals)
    source = "deterministic"

    if github_models_configured?
      llm = fetch_llm_reco(ranked, totals, adjusted)
      if llm.present?
        reco = llm
        source = "deterministic+llm_reco"
      end
    end

    {
      scores: ranked.to_h { |name, score| [ name, score.round(2) ] },
      detail: adjusted.transform_values { |crits| crits.transform_values { |s| s.round(2) } },
      weights: weights,
      reco: reco,
      source: source
    }
  end

  private

  def github_models_configured?
    ENV["GITHUB_TOKEN"].present? || ENV["OPENAI_API_KEY"].present?
  end

  def normalized_weights
    raw = @p[:weights].is_a?(Hash) ? @p[:weights] : {}
    CRITERIA.keys.index_with do |key|
      v = raw[key].to_f
      v = 50.0 if v <= 0
      v
    end
  end

  def apply_contextual_adjustments(matrix)
    erp = @p.dig(:stack, :erp).to_s.downcase
    crm = @p.dig(:stack, :crm).to_s.downcase
    pim = ActiveModel::Type::Boolean.new.cast(@p.dig(:stack, :pim_planned))

    matrix = deep_dup_matrix(matrix)

    # Sage X3 : bonus intégration ERP côté plateformes orientées B2B / API
    if erp.include?("sage")
      bump!(matrix, "OroCommerce", "erp_integration", 0.4)
      bump!(matrix, "Adobe Commerce", "erp_integration", 0.2)
    end

    if crm.include?("salesforce")
      bump!(matrix, "Shopify Plus", "time_to_market", 0.2)
    end

    unless pim
      bump!(matrix, "OroCommerce", "pim_ecosystem", -0.2)
      bump!(matrix, "BigCommerce B2B", "pim_ecosystem", -0.15)
    end

    budget = @p[:budget_band].to_i
    if budget <= 2
      bump!(matrix, "Shopify Plus", "tco", 0.3)
      bump!(matrix, "BigCommerce B2B", "tco", 0.2)
    elsif budget >= 4
      bump!(matrix, "OroCommerce", "b2b_native", 0.2)
      bump!(matrix, "Adobe Commerce", "b2b_native", 0.15)
    end

    matrix
  end

  def deep_dup_matrix(m)
    m.transform_values { |row| row.transform_values { |v| v } }
  end

  def bump!(matrix, solution, criterion, delta)
    row = matrix[solution] || return
    row[criterion] = [ [ row[criterion].to_f + delta, 5.0 ].min, 1.0 ].max
  end

  def compute_totals(matrix, weights)
    wsum = weights.values.sum
    wsum = 1.0 if wsum <= 0

    SOLUTIONS.index_with do |name|
      row = matrix[name]
      next 0.0 unless row

      num = CRITERIA.keys.sum { |c| weights[c].to_f * row[c].to_f }
      num / wsum
    end
  end

  def build_reco_text(ranked, totals)
    return "Pas de résultat." if ranked.blank?

    winner = ranked.first.first
    second = ranked[1]&.first
    <<~TXT.strip
      Classement (démo) : 1) #{winner} (#{totals[winner].round(2)}) — 2) #{second} (#{totals[second].round(2)}).
      La pondération et le contexte SI (ERP, PIM) modulent les scores de base. Pour une décision réelle, validez avec ateliers, intégrateurs et chiffrage détaillé.
    TXT
  end

  def fetch_llm_reco(ranked, totals, _adjusted)
    prompt = <<~PROMPT.strip
      Tu es un consultant e-commerce B2B. Résume en 5-8 phrases en français une recommandation pour le client,
      à partir du classement suivant (scores sur 5 pondérés) : #{ranked.to_h { |k, v| [ k, v.round(2) ] }}.
      Contexte : ERP #{@p.dig(:stack, :erp)}, CRM #{@p.dig(:stack, :crm)}, PIM prévu : #{@p.dig(:stack, :pim_planned)}.
      Ton professionnel, sans markdown, sans liste à puces.
    PROMPT

    GithubModelsClient.new.chat(
      messages: [ { role: "user", content: prompt } ],
      max_tokens: 900,
      temperature: 0.3
    ).presence
  rescue StandardError => e
    Rails.logger.warn("[FramingBenchmarkService] LLM: #{e.message}")
    nil
  end
end
