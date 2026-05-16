# frozen_string_literal: true

module CatalogProducts
  class SearchQuery < BaseQuery
    include TextNormalizer

    STOP_WORDS = %w[
      moins plus entre stock disponible euro euros
      montre montres affiche listes liste voir voit donne donner envoie
      moi toi vous nous leur
      les des un une le la ce cet cette ces
      son sa ses nos vos tes mes mon ma ton ta
      tout toute tous toutes
      catalogue catalogues produits produit articles article
      complet complets entier entiere
      dans sur pour avec sans chez par
      instant instants
      cherche cherches chercher cherchez cherchons
      recherche recherches rechercher
      trouve trouves trouver trouvez
      souhaite souhaites souhaiter souhaitez veux voudrais aimerais
      besoin propose montrez
      paire paires
      modele modèles modeles
    ].freeze

    SHOE_TOKENS = %w[chaussure chaussures basket baskets chaussette chaussettes].freeze

    def initialize(raw_query:, only_in_stock: false, scope: CatalogProduct.all)
      @raw_query = raw_query
      @only_in_stock = only_in_stock
      @scope = scope
    end

    def call
      return scope.none if raw_query.blank?

      filtered = scoped_with_category(scope)
      extracted_keywords.each do |keyword|
        filtered = filtered.where("name ILIKE ? OR style_tags ILIKE ?", "%#{keyword}%", "%#{keyword}%")
      end

      min_cents, max_cents = extracted_budget_cents
      filtered = filtered.where("price_cents >= ?", min_cents) if min_cents
      filtered = filtered.where("price_cents <= ?", max_cents) if max_cents
      filtered = filtered.in_stock if only_in_stock

      filtered.limit(20)
    end

    private

    attr_reader :raw_query, :only_in_stock, :scope

    def normalized_query
      @normalized_query ||= begin
        q = normalize_typos(raw_query.to_s.downcase.strip)
        q = q.gsub(/[-‐‑]/, " ")
        q = q.gsub(/[^\w\s,€]/, "")
        CatalogQuerySpelling.apply(q)
      end
    end

    def scoped_with_category(initial_scope)
      if normalized_query.match?(/\b(chaussures?|baskets?)\b/)
        return initial_scope.where("category ILIKE ?", "%chaussure%")
      end

      initial_scope
    end

    def extracted_keywords
      normalized_query.scan(/\b[a-zà-ÿ]{3,}\b/) - STOP_WORDS - %w[de en] - SHOE_TOKENS
    end

    def extracted_budget_cents
      min_cents = nil
      max_cents = nil

      if normalized_query =~ /moins de (\d+)\s*(?:€|euros?\b)/
        max_cents = Regexp.last_match(1).to_i * 100
      end
      if normalized_query =~ /plus de (\d+)\s*(?:€|euros?\b)/
        min_cents = Regexp.last_match(1).to_i * 100
      end
      if normalized_query =~ /entre (\d+)\s*(?:€|euros?\b)?\s*et\s*(\d+)\s*(?:€|euros?\b)/
        min_cents = Regexp.last_match(1).to_i * 100
        max_cents = Regexp.last_match(2).to_i * 100
      end

      [ min_cents, max_cents ]
    end
  end
end
