# frozen_string_literal: true

# Correction légère des requêtes catalogue : fautes fréquentes + rapprochement
# (distance de Levenshtein ≤ 1) sur un petit vocabulaire métier (tags / e-commerce).
# Sans dépendance externe ni extension PostgreSQL.
class CatalogQuerySpelling
  TYPO_MAP = {
    "courrir" => "running",
    "runing" => "running",
    "runnig" => "running",
    "runnin" => "running",
    "roning" => "running",
    "runnning" => "running",
    "traill" => "trail",
    "bascket" => "basket",
    "basquet" => "basket",
    "baskett" => "baskets",
    "baskeet" => "basket",
    "chassure" => "chaussures",
    "chaussire" => "chaussures",
    "chausure" => "chaussures",
    "chausseur" => "chaussures",
    "chausures" => "chaussures",
    "recoverry" => "recovery",
    "recoveri" => "recovery",
    "performence" => "performance",
    "performanse" => "performance",
    "hoodiee" => "hoodie",
    "midlayr" => "midlayer",
    "textil" => "textile",
    "textille" => "textile",
    "accesoire" => "accessoire",
    "accessoir" => "accessoire",
    "acessoire" => "accessoire",
    "ruptur" => "rupture",
    "rupturre" => "rupture",
    "catalog" => "catalogue",
    "cataloguee" => "catalogue",
    "livraisont" => "livraison"
  }.freeze

  # Mots utiles pour le catalogue démo (tags, catégories, usage).
  DOMAIN_TOKENS = %w[
    running trail road entry recovery comfort performance carbon winter tight
    hoodie midlayer bag urban commute wearable training sport jogging sac
    chaussure chaussures basket baskets textile textiles accessoire accessoires
    rupture stock commande livraison catalogue produit produits
  ].freeze

  MIN_TOKEN_LENGTH = 4

  class << self
    def apply(text)
      s = text.to_s
      return s if s.blank?

      s.gsub(/\b[a-zà-ÿ]{#{MIN_TOKEN_LENGTH},}\b/) { |m| correct_token(m) }
    end

    private

    def correct_token(raw)
      down = raw.downcase
      fixed = correct_word(down)
      fixed == down ? raw : fixed
    end

    def correct_word(w)
      return w if w.length < MIN_TOKEN_LENGTH
      return TYPO_MAP[w] if TYPO_MAP.key?(w)
      return w if DOMAIN_TOKENS.include?(w)

      candidates = DOMAIN_TOKENS.select do |d|
        (w.length - d.length).abs <= 1 && levenshtein(w, d) <= 1
      end
      return w if candidates.empty?

      candidates.min_by { |d| [ levenshtein(w, d), (d.length - w.length).abs ] }
    end

    def levenshtein(a, b)
      a = a.chars
      b = b.chars
      m, n = a.length, b.length
      return n if m.zero?
      return m if n.zero?

      d = Array.new(m + 1) { |i| [ i ] + [ 0 ] * n }
      (1..n).each { |j| d[0][j] = j }

      (1..m).each do |i|
        (1..n).each do |j|
          cost = (a[i - 1] == b[j - 1]) ? 0 : 1
          d[i][j] = [
            d[i - 1][j] + 1,
            d[i][j - 1] + 1,
            d[i - 1][j - 1] + cost
          ].min
        end
      end
      d[m][n]
    end
  end
end
