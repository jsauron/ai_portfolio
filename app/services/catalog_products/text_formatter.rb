# frozen_string_literal: true

module CatalogProducts
  class TextFormatter
    class << self
      include ProductPresenter

      def catalog_products_plain
        return "Catalogue non disponible." if CatalogProduct.none?

        OrderedQuery.call.map { |product| format_product_line(product) }.join("\n")
      end

      def catalog_search(query, only_in_stock: false)
        return "Aucun produit trouvé." if query.blank?

        products = SearchQuery.call(raw_query: query, only_in_stock: only_in_stock).to_a
        return "Aucun produit ne correspond à cette recherche." if products.empty?

        products.map { |product| format_product_line(product) }.join("\n")
      end

      def outfit_from_context(arg, merged_message: nil)
        blob = [ merged_message, arg ].compact.map { |s| s.to_s.strip }.reject(&:blank?).join(" ").downcase
        tags = extract_tags(blob)
        budget = extract_budget(blob)

        products = CatalogProduct.recommend_outfit(tags: tags, budget: budget)
        return "Aucun produit ne correspond à ces critères." if products.empty?

        products.map { |product| format_product_line(product) }.join("\n")
      end

      def weekly_top_products
        products = WeeklyTopQuery.call.to_a
        return "Aucun produit en base pour le classement." if products.empty?

        header = "Top 3 de la semaine (démo, classés par chiffre d'affaires) :"
        body = products.each_with_index.map { |product, idx| format_weekly_top_line(product, idx + 1) }
        [ header, *body ].join("\n")
      end

      def stock_outages
        query_result = StockOutagesQuery.call
        lines = []
        query_result[:ruptures].each { |product| lines << "#{product.sku} - #{product.name} : rupture de stock" }
        query_result[:low_stock].each do |product|
          lines << "#{product.sku} - #{product.name} : stock limité (#{product.stock_quantity} dispo)"
        end
        return "Tous les produits sont en stock suffisant." if lines.empty?

        lines.join("\n")
      end

      def catalog_overview_for_llm(max_lines)
        return "Catalogue non disponible." if CatalogProduct.none?

        n = [ max_lines.to_i, 1 ].max
        OrderedQuery.call(limit: n).map { |product| format_product_line(product) }.join("\n")
      end

      private

      def extract_tags(blob)
        tags = []
        tags << "running" if blob.match?(/\brunning\b/)
        tags << "trail" if blob.match?(/\btrail\b/)
        tags << "running" if tags.empty? && blob.match?(/\b(tenue|outfit|courir|course|weekend|week-end)\b/)
        tags = [ "running" ] if tags.empty?
        tags.uniq
      end

      def extract_budget(blob)
        budget = {}
        if blob =~ /moins de (\d+)\s*€/
          budget[:max] = Regexp.last_match(1).to_i
        end
        if blob =~ /plus de (\d+)\s*€/
          budget[:min] = Regexp.last_match(1).to_i
        end
        if blob =~ /entre (\d+)\s*et\s*(\d+)\s*€/
          budget[:min] = Regexp.last_match(1).to_i
          budget[:max] = Regexp.last_match(2).to_i
        end
        budget
      end
    end
  end
end
