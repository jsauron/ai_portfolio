# app/models/concerns/product_filter.rb
module ProductFilter
    extend ActiveSupport::Concern
  
    class_methods do
      # Recommande une tenue selon tags et budget
      # tags : array de strings, ex: ["running", "trail"]
      # budget : hash avec :min et/ou :max
      def recommend_outfit(tags: [], budget: {})
        return none if tags.blank?
  
        # On récupère d'abord tous les produits avec stock
        scope = available_products
  
        # Filtrage par style_tags : match si au moins un tag
        scope = scope.where(
          tags_match_clause(tags),
          *tags_match_values(tags)
        )
  
        # Filtrage par budget (€ côté app → price_cents en base)
        if budget[:min].present?
          scope = scope.where("price_cents >= ?", budget[:min].to_i * 100)
        end
        if budget[:max].present?
          scope = scope.where("price_cents <= ?", budget[:max].to_i * 100)
        end
  
        scope.order(:category) # on peut ajuster l'ordre
      end
  
      # Scope pour tous les produits disponibles (stock > 0)
      def available_products
        where("stock_quantity > 0")
      end
  
      private
  
      # Génère la clause SQL pour matching tags (au moins 1 tag présent)
      def tags_match_clause(tags)
        tags.map { |t| "style_tags ILIKE ?" }.join(" OR ")
      end
  
      def tags_match_values(tags)
        tags.map { |t| "%#{t}%" }
      end
    end
  end