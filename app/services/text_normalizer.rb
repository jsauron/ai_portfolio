# frozen_string_literal: true

module TextNormalizer
  extend self

  def normalize_typos(text)
    text.to_s.gsub(/runningh/i, "running")
             .gsub(/\bcouri+r\b/i, "running")
             .gsub(/\bcou(r)+ir\b/i, "running")
             .gsub(/÷\s*\$/, "€")
             .gsub(/\$\s*$/, "€")
             .gsub(/\bbasket\s+a\s+/i, "basket ")
             .strip
  end

  def strip_budget_phrases(text)
    text.to_s.gsub(/\b(€|\beuros?\b|\bmoins de\b|\bplus de\b|\bentre\b)[^\.]*\b/i, "").strip
  end
end
