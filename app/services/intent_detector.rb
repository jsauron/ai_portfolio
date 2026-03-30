# frozen_string_literal: true

# Classification pure du texte utilisateur : social vs métier, type de requête.
# Aucun accès DB. Utilisable via IntentDetector.social_conversation_only?(text).
class IntentDetector
  include TextNormalizer

  class << self
    include TextNormalizer

    def social_conversation_only?(text)
      t = text.to_s.downcase.strip
      return false if t.blank?
      return false if business_related_message?(t)

      t.length < 120 && casual_conversation_message?(t)
    end

    def business_related_message?(text)
      t = text.to_s.downcase
      t.match?(/\bord-\d{4}-\d+\b/i) ||
        t.match?(/\d+\s*(€|euros?\b)/) ||
        t.match?(/\b(catalogue|produits?|articles?|stocks?|ruptures?|commandes?|livraison|suivi|tenue|outfit|ensembles?|looks?|semaine|ventes?|tops?|meilleur|perform|chaussures?|baskets?|running|trail|textiles?|accessoires?|disponibles?|prix|budget|promo|acheter|panier|montre|liste|cherche|chercher|trouver|faible|limité|limitée|voir|vois|recommande|suggestion|propose|sku)\b/)
    end

    def social_greeting_message?(text)
      t = text.to_s.downcase
      t.match?(/\b(salut|bonjour|bonsoir|coucou|hey|hello|\bhi\b|yo\b|good morning|bonjours?)\b/i)
    end

    def social_thanks_message?(text)
      t = text.to_s.downcase
      t.match?(/\b(merci|thanks|thank you|thx)\b/i)
    end

    def social_farewell_message?(text)
      t = text.to_s.downcase
      t.match?(/\b(au revoir|aurevoir|bye|à plus|a plus|ciao|bonne journée|bonne soirée)\b/i)
    end

    def social_wellbeing_message?(text)
      t = text.to_s.downcase
      t.match?(/\b(ça va\b|ca va|comment vas-tu|comment tu vas|comment allez-vous|tu vas bien|vous allez bien|how are you)\b/i)
    end

    def casual_conversation_message?(text)
      social_greeting_message?(text) ||
        social_thanks_message?(text) ||
        social_farewell_message?(text) ||
        social_wellbeing_message?(text) ||
        text.to_s.match?(/\b(ok|d'accord|super|génial|genial|bisous|plaisir)\b/i)
    end

    def catalog_full_list_intent?(text)
      t = text.to_s.downcase
      t.match?(/\b(montre|affiche|liste|voir|donne|envoie).*\bcatalogue\b/i) ||
        t.match?(/\bcatalogue\b.*\b(produits?|articles?|complet|entier|tous)\b/i) ||
        t.match?(/\b(tous|l\s*ensemble|liste)\s+(les\s+)?(produits?|articles?|sku)\b/i)
    end

    def focused_product_search?(text)
      t = text.to_s.downcase
      return false if catalog_full_list_intent?(t)

      t.match?(/\b(chaussures?|baskets?)\b/) &&
        (t.match?(/\b(running|trail)\b/) || t.match?(/\d/) || t.match?(/\b(moins|plus|entre)\b/))
    end

    def catalog_search_intent?(text)
      t = text.to_s.downcase
      return false if catalog_full_list_intent?(t)
      return true if focused_product_search?(t)
      return false if outfit_intent?(t)

      t.match?(/\b(cherche|cherches|chercher|cherchez|cherchons|recherche|recherches|rechercher|trouve|trouves|trouver|trouvez|catalogue|article|produit|produits|articles)\b/) ||
        (t.match?(/\b(textiles?|accessoires?|sac|sacs|hoodie|tight)\b/) &&
          t.match?(/\b(running|trail|sport|€|euros?|prix|budget|moins|plus|entre)\b/))
    end

    def outfit_intent?(text)
      t = text.to_s.downcase
      t.match?(/\b(tenue|outfit|look|ensemble|vetement|vêtement)\b/) ||
        (t.match?(/\b(courir|course|weekend|week-end)\b/) && t.match?(/\b(tenue|outfit|ensemble|look|complet)\b/))
    end

    def stock_outage_intent?(text)
      t = text.to_s.downcase
      t.match?(/\bruptures?\b|rupture\s+de\s+stock|stock\s*(faible|limité|limite)|\bstocks?\s+faibles?\b/i)
    end

    def weekly_top_intent?(text)
      t = text.to_s.downcase
      t.match?(/\b(top|meilleurs?|ventes?|perform).*\bsemaine\b|\bsemaine\b.*\b(top|meilleurs?|ventes?|perform)/i)
    end

    def topic_switch_message?(text)
      t = normalize_typos(text.to_s)
      return true if stock_outage_intent?(t)
      return true if weekly_top_intent?(t)
      return true if outfit_intent?(t)
      return true if t.match?(/\b(montre|liste).*\bcatalogue\b|\bcatalogue\b.*\b(produits?|complet)\b/i)
      catalog_search_intent?(t) && !t.match?(/\bord-\d{4}-\d+\b/i)
    end

    def price_refinement_message?(text)
      !!text.to_s.match(/\b(€|\beuros?\b|\bmoins de\b|\bplus de\b|\bentre\b)/i)
    end
  end
end
