# frozen_string_literal: true

# Transformation texte brut → réponse lisible pour l'assistant.
# Aucun accès DB direct ; consomme IntentDetector, CatalogProducts::TextFormatter,
# Orders::OrderQuery pour assembler le contexte LLM.
class ResponseFormatter
  TOOL_LINE = /TOOL:(\w+)\(([^)]*)\)/i

  class << self
    def sanitize_plain_reply(text)
      return "" if text.blank?

      s = text.to_s
      s = s.gsub(/<br\s*\/?>/i, " ")
      s = s.gsub(/\*\*([^*]+)\*\*/, '\1')
      s = s.gsub(/`([^`]+)`/, '\1')
      s.gsub(/\*{1,2}/, "").strip
    end

    def synthesis_fallback(tool_name, user_message, data_block)
      intro = case tool_name.to_s.downcase
      when "catalog_search" then catalog_search_fallback_intro(user_message)
      when "order_status" then "Voici ce qu'on trouve pour cette commande :"
      when "stock_outages" then "Voici l'état des ruptures et des stocks limités :"
      when "weekly_top_products" then "Voici le top des ventes de la semaine (démo) :"
      when "catalog_products" then "Voici le catalogue produits (démo) :"
      when "outfit_recommendation" then "Voici une suggestion de tenue (démo) :"
      else "Voici les informations extraites de la base :"
      end
      [ intro, data_block ].compact.join("\n\n")
    end

    def catalog_search_reply(user_message, data_block)
      body = data_block.to_s.strip
      return [ catalog_search_no_results_intro(user_message), body ].join("\n\n") if catalog_search_empty?(body)

      count = body.lines.count { |line| line.include?(" — ") }
      intro = catalog_search_match_intro(user_message, count)
      [ intro, body ].join("\n\n")
    end

    def merge_ai_prefix_with_tool_body(ai_reply, tool_name, tool_body, user_message)
      prefix = ai_reply.to_s.gsub(TOOL_LINE, "").strip
      if tool_name.to_s.downcase == "catalog_search"
        intro = prefix.presence || catalog_search_fallback_intro(user_message)
        [ intro, tool_body ].compact.join("\n\n")
      else
        [ prefix.presence, tool_body ].compact.join("\n\n")
      end
    end

    def catalog_search_fallback_intro(user_message)
      msg = user_message.to_s.strip
      return "Voici ce que donne le catalogue (démo) :" if msg.blank?

      recap = msg.truncate(200, omission: "…", separator: " ")
      "D'accord. Pour reformuler ce que tu demandes : « #{recap} ».\n\nVoici les articles qui correspondent dans notre catalogue démo :"
    end

    def catalog_search_match_intro(user_message, count)
      recap = user_message.to_s.strip.truncate(200, omission: "…", separator: " ")
      match_label = count == 1 ? "un article qui correspond" : "#{count} articles qui correspondent"
      return "J'ai trouvé #{match_label} dans le catalogue démo :" if recap.blank?

      "Tu recherches : « #{recap} ».\n\nJ'ai trouvé #{match_label} dans le catalogue démo :"
    end

    def catalog_search_no_results_intro(user_message)
      recap = user_message.to_s.strip.truncate(200, omission: "…", separator: " ")
      return "Je n'ai pas trouvé d'article correspondant dans le catalogue démo." if recap.blank?

      "Tu recherches : « #{recap} ».\n\nJe n'ai pas trouvé d'article correspondant dans le catalogue démo."
    end

    def catalog_search_empty?(body)
      body.blank? || body.match?(/\A(?:Aucun produit trouvé\.|Aucun produit ne correspond)/i)
    end

    def social_fallback_reply(text)
      t = text.to_s.downcase.strip
      if IntentDetector.social_farewell_message?(t)
        "À bientôt ! Reviens quand tu veux pour le catalogue, une commande ou une question stock."
      elsif IntentDetector.social_thanks_message?(t)
        "Avec plaisir ! Si tu as une autre question sur un produit ou une commande, je suis là."
      elsif IntentDetector.social_wellbeing_message?(t)
        "Très bien, merci ! Et toi, dis-moi ce dont tu as besoin : article, commande ou stock ?"
      elsif IntentDetector.social_greeting_message?(t)
        "Bonjour ! Je suis l'assistant de cette boutique démo. Tu peux me demander une recherche produit, le catalogue, le suivi d'une commande ou l'état des stocks — que veux-tu faire ?"
      else
        "Je t'écoute : produit, commande ou stock ?"
      end
    end

    def llm_social_reply_ill_fitted_to_user?(user_message, ai_plain_text)
      return false if ai_plain_text.blank?
      return false unless IntentDetector.social_greeting_message?(user_message)

      ai = ai_plain_text.downcase
      return false if ai.match?(/\b(bonjour|salut|coucou|hello|\bhey\b|hi\b|bonsoir|bienvenue)\b/)
      return false if ai.match?(/comment\s+(puis[- ]?je|je\s+peux)|que\s+(puis[- ]?je|souhait)|qu['']est[- ]ce\s+que/)

      true
    end

    def llm_context_for_prompt(session_catalog_ctx: nil, max_catalog_lines: 45, max_orders: 10)
      lines = []
      lines << "--- Vue catalogue (extrait indexé, démo) ---"
      lines << CatalogProducts::TextFormatter.catalog_overview_for_llm(max_catalog_lines)
      lines << "--- Historique des commandes (démo) ---"
      lines << Orders::OrderQuery.order_history_context_for_llm(max_orders)
      if session_catalog_ctx.present?
        lines << "--- Préférences / sujets récents (session) ---"
        lines << session_catalog_ctx.to_s.truncate(800)
      end
      lines.join("\n\n")
    end
  end
end
