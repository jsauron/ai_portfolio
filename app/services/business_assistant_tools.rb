# frozen_string_literal: true

# Classe d'outils pour l'agent e-commerce.
# Fournit : recherche catalogue, suivi commandes, suivi stock, recommandations outfits, top produits.
# Extension : BusinessAssistantTools.register_tool("mon_outil") { |arg:, merged_message:| "…" }
class BusinessAssistantTools
  TOOL_LINE = /TOOL:(\w+)\(([^)]*)\)/i
  MARGIN_AROUND = 20 * 100

  # Mots retirés des requêtes catalog_search (sinon AND sur « montre », « catalogue », etc. → 0 résultat).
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
    # -------------------------
    # Nettoyage de la réponse texte
    # -------------------------
    def sanitize_plain_reply(text)
      return "" if text.blank?

      s = text.to_s
      s = s.gsub(/<br\s*\/?>/i, " ")         # ← enlève les <br> HTML
      s = s.gsub(/\*\*([^*]+)\*\*/, '\1')
      s = s.gsub(/`([^`]+)`/, '\1')
      s.gsub(/\*{1,2}/, "").strip
    end

    # -------------------------
    # Détection intentions
    # -------------------------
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

    # Réponse de secours quand le LLM ne dit rien ou dit quelque chose de mal adapté (ex. « merci » après « hello »).
    def social_fallback_reply(text)
      t = text.to_s.downcase.strip
      if social_farewell_message?(t)
        "À bientôt ! Reviens quand tu veux pour le catalogue, une commande ou une question stock."
      elsif social_thanks_message?(t)
        "Avec plaisir ! Si tu as une autre question sur un produit ou une commande, je suis là."
      elsif social_wellbeing_message?(t)
        "Très bien, merci ! Et toi, dis-moi ce dont tu as besoin : article, commande ou stock ?"
      elsif social_greeting_message?(t)
        "Bonjour ! Je suis l’assistant de cette boutique démo. Tu peux me demander une recherche produit, le catalogue, le suivi d’une commande ou l’état des stocks — que veux-tu faire ?"
      else
        "Je t’écoute : produit, commande ou stock ?"
      end
    end

    def llm_social_reply_ill_fitted_to_user?(user_message, ai_plain_text)
      return false if ai_plain_text.blank?
      return false unless social_greeting_message?(user_message)

      ai = ai_plain_text.downcase
      return false if ai.match?(/\b(bonjour|salut|coucou|hello|\bhey\b|hi\b|bonsoir|bienvenue)\b/)
      return false if ai.match?(/comment\s+(puis[- ]?je|je\s+peux)|que\s+(puis[- ]?je|souhait)|qu['’]est[- ]ce\s+que/)

      # Sinon : souvent un texte générique type « merci, je suis là » — peu adapté à « hello ».
      true
    end

    # Liste / vue d’ensemble du catalogue (pas une recherche filtrée).
    def catalog_full_list_intent?(text)
      t = text.to_s.downcase
      t.match?(/\b(montre|affiche|liste|voir|donne|envoie).*\bcatalogue\b/i) ||
        t.match?(/\bcatalogue\b.*\b(produits?|articles?|complet|entier|tous)\b/i) ||
        t.match?(/\b(tous|l\s*ensemble|liste)\s+(les\s+)?(produits?|articles?|sku)\b/i)
    end

    # Chaussures/baskets + running ou budget : recherche produit, pas tenue complète.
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

    # Nouveau sujet court : ne pas recoller le contexte (ex. numéro de commande précédent).
    def topic_switch_message?(text)
      t = normalize_typos(text.to_s)
      return true if stock_outage_intent?(t)
      return true if weekly_top_intent?(t)
      return true if outfit_intent?(t)
      return true if t.match?(/\b(montre|liste).*\bcatalogue\b|\bcatalogue\b.*\b(produits?|complet)\b/i)
      catalog_search_intent?(t) && !t.match?(/\bord-\d{4}-\d+\b/i)
    end

    # -------------------------
    # Détection d'un message avec mention de budget/prix
    # -------------------------
    def price_refinement_message?(text)
      !!text.to_s.match(/\b(€|\beuros?\b|\bmoins de\b|\bplus de\b|\bentre\b)/i)
    end

    # Supprime les mentions budget pour le merge des messages courts
    def strip_budget_phrases(text)
      text.to_s.gsub(/\b(€|\beuros?\b|\bmoins de\b|\bplus de\b|\bentre\b)[^\.]*\b/i, "").strip
    end

    # -------------------------
    # Méthode principale d’amélioration de la réponse LLM
    # -------------------------
    # Quand les heuristiques suffisent à choisir un outil : exécuter tout de suite la requête DB,
    # puis laisser le LLM reformuler / enrichir (voir AssistantController#chat).
    def prefetch_tool_bundle(user_message, merged_message)
      return nil if social_conversation_only?(user_message.to_s.strip)

      m = normalize_typos(merged_message.to_s)
      u = user_message.to_s.strip
      h = heuristic_tool(m, user_message: u)
      return nil unless h

      body = run_tool(h[:name], h[:arg], merged_message: m)
      { name: h[:name], arg: h[:arg], body: body }
    end

    # Réponse minimale quand la synthèse LLM est indisponible mais les données outil sont déjà là.
    def synthesis_fallback(tool_name, user_message, data_block)
      intro = case tool_name.to_s.downcase
              when "catalog_search" then catalog_search_fallback_intro(user_message)
              when "order_status" then "Voici ce qu’on trouve pour cette commande :"
              when "stock_outages" then "Voici l’état des ruptures et des stocks limités :"
              when "weekly_top_products" then "Voici le top des ventes de la semaine (démo) :"
              when "catalog_products" then "Voici le catalogue produits (démo) :"
              when "outfit_recommendation" then "Voici une suggestion de tenue (démo) :"
              else
                if dynamic_tools.key?(tool_name.to_s.downcase)
                  "Voici le résultat (outil #{tool_name}) :"
                else
                  "Voici les informations extraites de la base :"
                end
              end
      [ intro, data_block ].compact.join("\n\n")
    end

    # Plugins / outils dynamiques (initializers, gems) : enregistrer un bloc qui renvoie du texte.
    # Signature : call(arg:, merged_message:)
    def register_tool(name, &block)
      raise ArgumentError, "bloc requis" unless block

      dynamic_tools[name.to_s.downcase] = block
    end

    def dynamic_tools
      @dynamic_tools ||= {}
    end

    # Après la réponse routeur du LLM (lignes TOOL:), exécute l’outil et retourne le même format que prefetch_tool_bundle.
    def tool_bundle_from_llm_reply(ai_reply, merged_message, user_message)
      return nil if social_conversation_only?(user_message.to_s.strip)

      merged = normalize_typos(merged_message.to_s)
      u = user_message.to_s.strip
      tools = ai_reply.to_s.scan(TOOL_LINE)
      pair = pick_tool_pair(tools, merged, user_message: u) if tools.any?
      pair ||= begin
        h = heuristic_tool(merged, user_message: u)
        [ h[:name], h[:arg] ] if h
      end
      return nil unless pair

      name, arg = pair
      arg = arg.to_s.strip.gsub(/^["']|["']$/, "")
      body = run_tool(name, arg, merged_message: merged)
      { name: name, arg: arg, body: body }
    end

    # Contexte passé au LLM de synthèse (catalogue, commandes, mémo session) — ne sert pas de source de vérité absolue pour les faits de la requête courante (voir bloc « Données système »).
    def llm_context_for_prompt(session_catalog_ctx: nil, max_catalog_lines: 45, max_orders: 10)
      lines = []
      lines << "--- Vue catalogue (extrait indexé, démo) ---"
      lines << catalog_overview_for_llm(max_catalog_lines)
      lines << "--- Historique des commandes (démo) ---"
      lines << order_history_context_for_llm(max_orders)
      if session_catalog_ctx.present?
        lines << "--- Préférences / sujets récents (session) ---"
        lines << session_catalog_ctx.to_s.truncate(800)
      end
      lines.join("\n\n")
    end

    def catalog_overview_for_llm(max_lines)
      n = [ max_lines.to_i, 1 ].max
      CatalogProduct.order(:category, :name).limit(n).map { |p| format_product_line(p) }.join("\n")
    end

    def order_history_context_for_llm(max_rows)
      n = [ max_rows.to_i, 1 ].max
      DemoOrder.includes(demo_order_items: :catalog_product).order(created_at: :desc).limit(n).map do |o|
        pieces = o.demo_order_items.map { |li| "#{li.catalog_product.sku} ×#{li.quantity}" }
        sku_part = pieces.presence&.join(", ") || "(aucune ligne)"
        eta = o.eta&.strftime("%d/%m/%Y") || "non précisée"
        "• #{o.order_number} — #{o.status} — #{o.destination_city} — livraison visée #{eta} — #{sku_part}"
      end.join("\n")
    end

    def enhance(user_message:, merged_message:, ai_reply:)
      reply = ai_reply.to_s
      u = user_message.to_s.strip

      # Social / conversation uniquement
      if social_conversation_only?(u)
        text_only = reply.gsub(TOOL_LINE, "").strip
        if text_only.present? && !llm_social_reply_ill_fitted_to_user?(u, text_only)
          return sanitize_plain_reply(text_only)
        end

        return sanitize_plain_reply(social_fallback_reply(u))
      end

      merged = normalize_typos(merged_message.to_s)
      tools = reply.scan(TOOL_LINE)

      if tools.any?
        pair = pick_tool_pair(tools, merged, user_message: u)
        if pair
          name, arg = pair
          arg = arg.to_s.strip.gsub(/^["']|["']$/, "")
          body = run_tool(name, arg, merged_message: merged)
          out = merge_ai_prefix_with_tool_body(reply, name, body, u)
          return sanitize_plain_reply(out)
        end
      end

      heuristic = heuristic_tool(merged, user_message: u)
      if heuristic
        body = run_tool(heuristic[:name], heuristic[:arg], merged_message: merged)
        out = merge_ai_prefix_with_tool_body(reply, heuristic[:name], body, u)
        return sanitize_plain_reply(out)
      end

      sanitize_plain_reply(reply)
    end

    # -------------------------
    # Helpers pour enhance
    # -------------------------
    def merge_ai_prefix_with_tool_body(ai_reply, tool_name, tool_body, user_message)
      prefix = ai_reply.to_s.gsub(TOOL_LINE, "").strip
      if tool_name.to_s.downcase == "catalog_search"
        intro = prefix.presence || catalog_search_fallback_intro(user_message)
        [ intro, tool_body ].compact.join("\n\n")
      else
        [ prefix.presence, tool_body ].compact.join("\n\n")
      end
    end

    # Si le modèle n’a écrit que la ligne TOOL:, on garde un minimum de contexte humain.
    def catalog_search_fallback_intro(user_message)
      msg = user_message.to_s.strip
      return "Voici ce que donne le catalogue (démo) :" if msg.blank?

      recap = msg.truncate(200, omission: "…", separator: " ")
      "D’accord. Pour reformuler ce que tu demandes : « #{recap} ».\n\nVoici les articles qui correspondent dans notre catalogue démo :"
    end

    def pick_tool_pair(tools, merged_message, user_message: "")
      return nil if tools.blank?
      m = normalize_typos(merged_message.to_s)
      usr = normalize_typos(user_message.to_s)
      downed = tools.map { |n, a| [ n.downcase, a.to_s.strip.gsub(/^["']|["']$/, "") ] }

      if usr.present? && stock_outage_intent?(usr)
        found = downed.find { |(n, _)| n == "stock_outages" }
        return found if found

        return nil
      end

      if usr.present? && weekly_top_intent?(usr)
        found = downed.find { |(n, _)| n == "weekly_top_products" }
        return found if found

        return nil
      end

      if usr.present? && (num = usr[/\bORD-\d{4}-\d+\b/i])
        found = downed.find { |(n, _)| n == "order_status" }
        return [ found[0], num ] if found

        return nil
      end

      if usr.present? && focused_product_search?(usr)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found

        return nil
      end

      if usr.present? && outfit_intent?(usr)
        found = downed.find { |(n, _)| n == "outfit_recommendation" }
        return found if found

        return nil
      end

      if usr.present? && catalog_full_list_intent?(usr)
        found = downed.find { |(n, _)| n == "catalog_products" }
        return found if found

        return nil
      end

      if usr.present? && catalog_search_intent?(usr)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found

        return nil
      end

      if (num = m[/\bORD-\d{4}-\d+\b/i])
        found = downed.find { |(n, _)| n == "order_status" }
        return found if found
      end

      if catalog_full_list_intent?(m)
        found = downed.find { |(n, _)| n == "catalog_products" }
        return found if found
      end

      if catalog_search_intent?(m)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found
      end

      return downed.first if business_related_message?(usr) || business_related_message?(m)

      nil
    end

    def heuristic_tool(merged, user_message: "")
      u = normalize_typos(user_message.to_s)
      t = normalize_typos(merged.to_s)

      if u.present?
        return { name: "stock_outages", arg: nil } if stock_outage_intent?(u)
        return { name: "weekly_top_products", arg: nil } if weekly_top_intent?(u)
        if (num = u[/\bORD-\d{4}-\d+\b/i])
          return { name: "order_status", arg: num }
        end
        return { name: "catalog_search", arg: u } if focused_product_search?(u)
        return { name: "outfit_recommendation", arg: nil } if outfit_intent?(u)
        return { name: "catalog_products", arg: nil } if catalog_full_list_intent?(u)
        return { name: "catalog_search", arg: u } if catalog_search_intent?(u)
      end

      if (num = t[/\bORD-\d{4}-\d+\b/i])
        { name: "order_status", arg: num }
      elsif stock_outage_intent?(t)
        { name: "stock_outages", arg: nil }
      elsif weekly_top_intent?(t)
        { name: "weekly_top_products", arg: nil }
      elsif focused_product_search?(t)
        { name: "catalog_search", arg: t }
      elsif outfit_intent?(t)
        { name: "outfit_recommendation", arg: nil }
      elsif catalog_full_list_intent?(t)
        { name: "catalog_products", arg: nil }
      elsif catalog_search_intent?(t)
        { name: "catalog_search", arg: t }
      else
        nil
      end
    end

    # -------------------------
    # Normalisation & typos
    # -------------------------
    def normalize_typos(text)
      text.to_s.gsub(/runningh/i, "running")
               .gsub(/\bcou(r)+ir\b/i, "running")
               .gsub(/÷\s*\$/, "€")
               .gsub(/\$\s*$/, "€")
               .gsub(/\bbasket\s+a\s+/i, "basket ")
               .strip
    end

    # -------------------------
    # Exécution d'un outil
    # -------------------------
    def run_tool(name, arg, merged_message: nil)
      key = name.to_s.downcase
      if (handler = dynamic_tools[key])
        return handler.call(arg: arg, merged_message: merged_message)
      end

      case key
      when "order_status" then order_status(arg.presence || "")
      when "stock_outages" then stock_outages
      when "weekly_top_products" then weekly_top_products
      when "catalog_products" then catalog_products_plain
      when "catalog_search"
        combined = [ merged_message, arg ].compact.map { |s| s.to_s.strip }.reject(&:blank?).join(" ").squish
        only_in_stock = combined.downcase.match?(/\b(stock|disponible|en stock)\b/)
        catalog_search(combined.presence || "", only_in_stock: only_in_stock)
      when "outfit_recommendation" then outfit_from_context(arg, merged_message: merged_message)
      else
        "Outil inconnu : #{name}"
      end
    end

    # -------------------------
    # Méthodes catalogue et commandes
    # -------------------------
    def catalog_products_plain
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

      # « chaussure » n’apparaît pas dans les noms : filtrer la catégorie, ne pas AND sur le mot seul.
      if q.match?(/\b(chaussures?|baskets?)\b/)
        scope = scope.where("category ILIKE ?", "%chaussure%")
      end
    
      # mots-clés pour filtrer le nom et style_tags (ET entre mots ; stopwords = bruit type « montre le catalogue »).
      shoe_tokens = %w[chaussure chaussures basket baskets chaussette chaussettes]
      keywords = q.scan(/\b[a-zà-ÿ]{3,}\b/) - CATALOG_SEARCH_STOP_WORDS - %w[de en] - shoe_tokens
      keywords.each do |k|
        scope = scope.where("name ILIKE ? OR style_tags ILIKE ?", "%#{k}%", "%#{k}%")
      end
    
      scope = scope.where("price_cents >= ?", min_cents) if min_cents
      scope = scope.where("price_cents <= ?", max_cents) if max_cents
      scope = scope.where("stock_quantity > 0") if only_in_stock
    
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

      header = "Top 3 de la semaine (démo, classés par chiffre d’affaires) :"
      body = products.each_with_index.map { |p, i| format_weekly_top_line(p, i + 1) }
      [ header, *body ].join("\n")
    end

    def stock_outages
      ruptures = CatalogProduct.where(stock_status: :rupture).order(:category, :name)
      low = CatalogProduct.where(stock_status: :low_stock).order(:category, :name)
      lines = []
      ruptures.each { |p| lines << "#{p.sku} - #{p.name} : rupture de stock" }
      low.each { |p| lines << "#{p.sku} - #{p.name} : stock limité (#{p.stock_quantity} dispo)" }
      return "Tous les produits sont en stock suffisant." if lines.empty?

      lines.join("\n")
    end

    def order_status(order_number)
      order = DemoOrder.includes(demo_order_items: :catalog_product).find_by(order_number: order_number)
      return "Commande introuvable." unless order

      lines = order.demo_order_items.map do |li|
        p = li.catalog_product
        "#{p.sku} — #{p.name} ×#{li.quantity}"
      end
      items = lines.presence&.join(" ; ") || "aucun article"
      eta = order.eta&.strftime("%d/%m/%Y") || "non précisée"
      qty = order.demo_order_items.sum(:quantity)
      <<~TXT.strip
        Commande #{order.order_number} — statut : #{order.status} (#{qty} article(s)).
        Transport : #{order.carrier} — suivi : #{order.tracking_number}.
        Livraison estimée : #{eta} — destination : #{order.destination_city}.
        Détail : #{items}.
      TXT
    end

    # -------------------------
    # Helpers
    # -------------------------
    def format_product_line(product)
      "#{product.sku} — #{product.name} (#{sprintf('%.2f €', product.price_euros)}) — #{format_stock_segment(product)}"
    end

    def format_stock_segment(product)
      n = product.stock_quantity.to_i
      return "rupture de stock" if product.rupture?

      if product.low_stock?
        "stock limité (#{n} disponible#{n > 1 ? 's' : ''})"
      else
        "#{n} en stock"
      end
    end

    def format_weekly_top_line(product, rank)
      ca_euros = product.week_revenue_cents.to_f / 100
      conv_pct = product.conversion_rate.to_f * 100
      "#{rank}) #{product.sku} — #{product.name} : #{sprintf('%.2f €', ca_euros)} de CA cette semaine, " \
        "#{product.week_units} unités vendues, taux de conversion #{sprintf('%.1f', conv_pct)} %"
    end
  end
end