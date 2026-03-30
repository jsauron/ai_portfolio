# frozen_string_literal: true

# Requêtes ActiveRecord sur CatalogProduct.
# Dépendances AR : CatalogProduct, CatalogQuerySpelling.
class CatalogQueryService
  CATALOG_SEARCH_STOP_WORDS = %w[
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

  class << self
    include TextNormalizer
    include ProductPresenter

    def catalog_products_plain
      return "Catalogue non disponible." if CatalogProduct.none?

      CatalogProduct.order(:category, :name).map do |p|
        format_product_line(p)
      end.join("\n")
    end

    def catalog_search(query, only_in_stock: false)
      return "Aucun produit trouvé." if query.blank?

      q = normalize_typos(query.downcase.strip)
      q = q.gsub(/[-‐‑]/, " ")
      q = q.gsub(/[^\w\s,€]/, "")
      q = CatalogQuerySpelling.apply(q)

      min_cents = nil
      max_cents = nil

      if q =~ /moins de (\d+)\s*(?:€|euros?\b)/
        max_cents = $1.to_i * 100
      end
      if q =~ /plus de (\d+)\s*(?:€|euros?\b)/
        min_cents = $1.to_i * 100
      end
      if q =~ /entre (\d+)\s*(?:€|euros?\b)?\s*et\s*(\d+)\s*(?:€|euros?\b)/
        min_cents = $1.to_i * 100
        max_cents = $2.to_i * 100
      end

      scope = CatalogProduct.all

      if q.match?(/\b(chaussures?|baskets?)\b/)
        scope = scope.where("category ILIKE ?", "%chaussure%")
      end

      shoe_tokens = %w[chaussure chaussures basket baskets chaussette chaussettes]
      keywords = q.scan(/\b[a-zà-ÿ]{3,}\b/) - CATALOG_SEARCH_STOP_WORDS - %w[de en] - shoe_tokens
      keywords.each do |k|
        scope = scope.where("name ILIKE ? OR style_tags ILIKE ?", "%#{k}%", "%#{k}%")
      end

      scope = scope.where("price_cents >= ?", min_cents) if min_cents
      scope = scope.where("price_cents <= ?", max_cents) if max_cents
      scope = scope.in_stock if only_in_stock

      products = scope.limit(20).to_a
      return "Aucun produit ne correspond à cette recherche." if products.empty?

      products.map { |p| format_product_line(p) }.join("\n")
    end

    def outfit_from_context(arg, merged_message: nil)
      blob = [ merged_message, arg ].compact.map { |s| s.to_s.strip }.reject(&:blank?).join(" ").downcase
      tags = []
      tags << "running" if blob.match?(/\brunning\b/)
      tags << "trail" if blob.match?(/\btrail\b/)
      tags << "running" if tags.empty? && blob.match?(/\b(tenue|outfit|courir|course|weekend|week-end)\b/)
      tags = [ "running" ] if tags.empty?

      budget = {}
      if blob =~ /moins de (\d+)\s*€/
        budget[:max] = $1.to_i
      end
      if blob =~ /plus de (\d+)\s*€/
        budget[:min] = $1.to_i
      end
      if blob =~ /entre (\d+)\s*et\s*(\d+)\s*€/
        budget[:min] = $1.to_i
        budget[:max] = $2.to_i
      end

      products = CatalogProduct.recommend_outfit(tags: tags.uniq, budget: budget)
      if products.any?
        products.map { |p| format_product_line(p) }.join("\n")
      else
        "Aucun produit ne correspond à ces critères."
      end
    end

    def weekly_top_products
      products = CatalogProduct.order(week_revenue_cents: :desc, week_units: :desc).limit(3).to_a
      return "Aucun produit en base pour le classement." if products.empty?

      header = "Top 3 de la semaine (démo, classés par chiffre d'affaires) :"
      body = products.each_with_index.map { |p, i| format_weekly_top_line(p, i + 1) }
      [ header, *body ].join("\n")
    end

    def stock_outages
      ruptures = CatalogProduct.ruptured.order(:category, :name)
      low = CatalogProduct.low_stock.order(:category, :name)
      lines = []
      ruptures.each { |p| lines << "#{p.sku} - #{p.name} : rupture de stock" }
      low.each { |p| lines << "#{p.sku} - #{p.name} : stock limité (#{p.stock_quantity} dispo)" }
      return "Tous les produits sont en stock suffisant." if lines.empty?

      lines.join("\n")
    end

    def catalog_overview_for_llm(max_lines)
      return "Catalogue non disponible." if CatalogProduct.none?

      n = [ max_lines.to_i, 1 ].max
      CatalogProduct.order(:category, :name).limit(n).map { |p| format_product_line(p) }.join("\n")
    end
  end
end
