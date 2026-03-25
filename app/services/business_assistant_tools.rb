# frozen_string_literal: true

# Outils métier pour l’agent e-commerce (SAV, stocks, analytics, reco).
class BusinessAssistantTools
  TOOL_LINE = /TOOL:(\w+)\(([^)]*)\)/i

  class << self
    def sanitize_plain_reply(text)
      return "" if text.blank?

      s = text.to_s
      s = s.gsub(/\*\*([^*]+)\*\*/, '\1')
      s = s.gsub(/`([^`]+)`/, '\1')
      s.gsub(/\*{1,2}/, "").strip
    end

    def run_tool(name, arg)
      case name.to_s.downcase
      when "order_status" then order_status(arg.presence || "")
      when "stock_outages" then stock_outages
      when "weekly_top_products" then weekly_top_products
      when "catalog_products" then catalog_products_plain
      when "catalog_search" then catalog_search(arg.presence || "")
      when "outfit_recommendation" then outfit_recommendation
      else
        "Outil inconnu : #{name}"
      end
    end

    def order_status(order_number)
      num = order_number.to_s.strip
      o = DemoOrder.includes(demo_order_items: :catalog_product).find_by("order_number ILIKE ?", num)
      return "Commande #{num} introuvable dans la base de démo." unless o

      lines = o.demo_order_items.map do |li|
        p = li.catalog_product
        "#{p.name} (#{p.sku}) × #{li.quantity}"
      end
      <<~TXT.strip
        Commande #{o.order_number}
        Statut : #{o.status} — Transporteur : #{o.carrier}
        Suivi : #{o.tracking_number} — ETA : #{o.eta&.strftime("%Y-%m-%d")} — Ville : #{o.destination_city}
        Articles : #{lines.join(' · ')}
      TXT
    end

    def stock_outages
      rows = CatalogProduct.where(stock_status: [ :rupture, :low_stock ]).order(:category, :name)
      return "Aucun produit en rupture ou stock limité (démo)." if rows.empty?

      header = "Stocks à surveiller (démo) :\n"
      header + rows.map { |p| format_product_line(p) }.join("\n")
    end

    def weekly_top_products
      rows = CatalogProduct.order(week_revenue_cents: :desc, week_units: :desc).limit(6)
      return "Pas encore de données de performance (démo)." if rows.empty?

      lines = rows.map.with_index(1) do |p, i|
        rev = format("%.2f", p.week_revenue_cents.to_f / 100)
        conv = p.conversion_rate.to_f
        "#{i}. #{p.name} (#{p.sku}) — CA semaine #{rev} € — unités #{p.week_units} — conv. #{format('%.1f', conv * 100)} %"
      end
      "Top produits cette semaine (démo) :\n" + lines.join("\n")
    end

    def catalog_products_plain
      rows = CatalogProduct.order(:category, :price_cents)
      "Catalogue (démo) :\n" + rows.map { |p| format_product_line(p) }.join("\n")
    end

    def catalog_search(query_text)
      text = normalize_typos(query_text.to_s)
      constraints = extract_price_constraints(text)
      scope = CatalogProduct.all

      unless generic_catalog_only?(text)
        if text.match?(/\b(chaussures?|baskets?|paires?)\b/i) || text.match?(/\bpaire\s+de\b/i)
          scope = scope.where("category ILIKE ?", "%chaussure%")
        elsif shoes_or_running_intent?(text) || running_intent?(text)
          scope = scope.where(
            "category ILIKE ? OR category ILIKE ? OR style_tags ILIKE ? OR name ILIKE ? OR name ILIKE ?",
            "%chaussure%", "%Chaussure%", "%running%", "%running%", "%Running%"
          )
        end
      end

      max_c = constraints[:max_cents]
      min_c = constraints[:min_cents]

      if min_c && max_c && min_c > max_c
        max_c = nil
      end

      if min_c
        scope = scope.where("price_cents >= ?", min_c)
      end
      if max_c
        scope = scope.where("price_cents <= ?", max_c)
      end

      scope = scope.order(:price_cents)
      rows = scope.to_a

      label = []
      label << "plafond #{format_money(max_c)}" if max_c
      label << "plancher #{format_money(min_c)}" if min_c
      label_txt = label.any? ? " · #{label.join(' · ')}" : ""

      if rows.empty?
        return "Aucun produit ne correspond à ces critères#{label_txt} (démo)."
      end

      intro = "Voici les articles du catalogue (démo)#{label_txt} :\n"
      intro + rows.map { |p| format_product_line(p) }.join("\n")
    end

    def outfit_recommendation
      shoes_scope = CatalogProduct.where("category ILIKE ?", "%Chaussure%")
                                  .where("style_tags ILIKE ? OR name ILIKE ?", "%running%", "%running%")
      shoe = shoes_scope.order(:stock_status, :price_cents).first

      haut = CatalogProduct.where("category ILIKE ?", "%Textile haut%").order(Arel.sql("RANDOM()")).first
      bas = CatalogProduct.where("category ILIKE ?", "%Textile bas%").order(Arel.sql("RANDOM()")).first
      acc = CatalogProduct.where("category ILIKE ?", "%Accessoire%").order(Arel.sql("RANDOM()")).first

      lines = []
      lines << (shoe ? format_product_line(shoe) : "(chaussure running non disponible)")
      lines << (haut ? format_product_line(haut) : nil)
      lines << (bas ? format_product_line(bas) : nil)
      lines << (acc ? format_product_line(acc) : nil)

      "Tenue running (sélection merchandising, démo) :\n" + lines.compact.join("\n")
    end

    # Réponse LLM + exécution TOOL: ou heuristiques
    def enhance(user_message:, merged_message:, ai_reply:)
      reply = ai_reply.to_s
      u = user_message.to_s.strip

      if social_conversation_only?(u)
        text_only = reply.gsub(TOOL_LINE, "").strip
        return sanitize_plain_reply(text_only) if text_only.present?

        return sanitize_plain_reply(
          "Très bien, merci ! Je suis là pour t’aider à trouver un article ou une info commande quand tu veux."
        )
      end

      merged = normalize_typos(merged_message.to_s)
      tools = reply.scan(TOOL_LINE)

      if tools.any?
        pair = pick_tool_pair(tools, merged)
        if pair
          name, arg = pair
          arg = arg.to_s.strip.gsub(/^["']|["']$/, "")
          body = run_tool(name, arg)
          return sanitize_plain_reply(body) if catalog_reply_only?(name, merged)

          prefix = reply.gsub(TOOL_LINE, "").strip
          out = [ prefix.presence, body ].compact.join("\n\n")
          return sanitize_plain_reply(out)
        end
      end

      heuristic = heuristic_tool(merged)
      if heuristic
        body = run_tool(heuristic[:name], heuristic[:arg])
        return sanitize_plain_reply(body) if catalog_reply_only?(heuristic[:name], merged)

        base = sanitize_plain_reply(reply)
        join = base.present? ? "#{base}\n\n#{body}" : body
        return sanitize_plain_reply(join)
      end

      sanitize_plain_reply(reply)
    end

    def catalog_reply_only?(tool_name, merged_message)
      tool_name.to_s.downcase == "catalog_search" && catalog_search_intent?(merged_message)
    end

    # Plusieurs lignes TOOL: possibles dans la réponse du LLM : choisir selon l'intention réelle.
    def pick_tool_pair(tools, merged_message)
      return nil if tools.blank?

      m = normalize_typos(merged_message.to_s)
      downed = tools.map { |n, a| [ n.downcase, a.to_s.strip.gsub(/^["']|["']$/, "") ] }

      if (num = m[/\bORD-\d{4}-\d+\b/i])
        found = downed.find { |(n, _)| n == "order_status" }
        return found if found

        return nil
      end

      if catalog_search_intent?(m)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found

        return nil
      end

      if m.match?(/\brupture\b|ruptures?\b|stock\s*(faible|limité)|en\s+rupture/i) && m.length < 400
        found = downed.find { |(n, _)| n == "stock_outages" }
        return found if found
      end

      if m.match?(/\b(top|performance|meilleurs?|ventes?)\b.*\b(semaine|semaine dernière)\b/i) ||
         m.match?(/\b(ca|chiffre|chiffres)\b.*\bsemaine\b/i)
        found = downed.find { |(n, _)| n == "weekly_top_products" }
        return found if found
      end

      if outfit_intent?(m) && !shoes_budget_search?(m)
        found = downed.find { |(n, _)| n == "outfit_recommendation" }
        return found if found
      end

      if m.match?(/\bcatalogue\b|\bproduits?\s+disponibles\b/i) && m.length < 180
        found = downed.find { |(n, _)| n == "catalog_products" }
        return found if found
      end

      downed.first
    end

    def heuristic_tool(merged)
      t = merged.to_s
      t = normalize_typos(t)

      if (num = t[/\bORD-\d{4}-\d+\b/i])
        return { name: "order_status", arg: num }
      end

      if t.match?(/\brupture\b|ruptures?\b|stock\s*(faible|limité)|en\s+rupture/i) && t.length < 400
        return { name: "stock_outages", arg: nil }
      end

      if t.match?(/\b(top|performance|meilleurs?|ventes?)\b.*\b(semaine|semaine dernière)\b/i) ||
         t.match?(/\b(ca|chiffre)\b.*\bsemaine\b/i)
        return { name: "weekly_top_products", arg: nil }
      end

      if outfit_intent?(t) && !shoes_budget_search?(t)
        return { name: "outfit_recommendation", arg: nil }
      end

      if catalog_search_intent?(t)
        return { name: "catalog_search", arg: t }
      end

      if t.match?(/\bcatalogue\b|\bproduits?\s+disponibles\b/i) && t.length < 180
        return { name: "catalog_products", arg: nil }
      end

      nil
    end

    def shoes_budget_search?(t)
      extract_price_constraints(t).values_at(:max_cents, :min_cents).compact.any? &&
        shoes_or_running_intent?(t)
    end

    def outfit_intent?(t)
      return false if shoes_budget_search?(t)

      if t.match?(/\b(tenue|ensemble|outfit|complète|complete)\b/i)
        return true
      end

      if t.match?(/\b(running|trail|jogging|courir)\b/i) && t.length >= 18
        return true
      end

      false
    end

    def catalog_search_intent?(t)
      return true if extract_price_constraints(t).values_at(:max_cents, :min_cents).compact.any?

      shoes_or_running_intent?(t) && t.match?(/\b(chaussures?|baskets?|running|course)\b/i)
    end

    def shoes_or_running_intent?(t)
      t.match?(/\b(chaussures?|baskets?|running|course|trail|jogging|paires?)\b/i) ||
        t.match?(/\bpaire\s+de\b/i)
    end

    def running_intent?(t)
      t.match?(/\b(running|trail|jogging|course)\b/i)
    end

    def generic_catalog_only?(t)
      t.match?(/\bcatalogue\b|\btous\b|\bliste\b/i) && !t.match?(/\b(chaussures?|baskets?|running)\b/i)
    end

    def extract_price_constraints(text)
      t = text.to_s
      max_c = nil
      min_c = nil

      if (n = extract_first_amount(t, %r{pas\s+plus\s+cher\s+que\s*(\d+)}i))
        max_c = n * 100
      elsif (n = extract_first_amount(t, %r{pas\s+plus\s+de\s*(\d+)}i))
        max_c = n * 100
      elsif (n = extract_first_amount(t, %r{moins\s+de\s*(\d+)}i))
        max_c = n * 100
      elsif (n = extract_first_amount(t, %r{max(?:imum)?\s*(?:de\s*)?(\d+)}i))
        max_c = n * 100
      elsif (m = t.match(%r{(?:autour\s+de|environ|vers)\s*(\d+)}i))
        max_c = (m[1].to_i * 1.2 * 100).round
      elsif (n = extract_first_amount(t, %r{<\s*(\d+)}))
        max_c = n * 100
      end

      if (n = extract_first_amount(t, %r{au[-\s]?dessus\s+de\s*(\d+)}i))
        min_c = n * 100
      elsif (n = extract_first_amount(t, %r{à\s+partir\s+de\s*(\d+)}i))
        min_c = n * 100
      elsif (n = extract_first_amount(t, %r{(?:supérieur|superieur)\s+à\s*(\d+)}i))
        min_c = n * 100
      elsif (n = extract_first_amount(t, %r{\bminimum\s*(?:de\s*)?(\d+)}i))
        min_c = n * 100
      elsif (m = t.match(/\bplus\s+de\s+(\d+)/i))
        unless t.match(/\bpas\s+plus\s+de\s*#{Regexp.escape(m[1])}/i)
          min_c = m[1].to_i * 100
        end
      end

      if min_c && max_c && min_c > max_c
        max_c = nil
      end

      { max_cents: max_c, min_cents: min_c }
    end

    def normalize_typos(text)
      text.to_s.gsub(/runningh/i, "running")
          .gsub(/÷\s*\$/, "€")
          .gsub(/\$\s*$/, "€")
          .gsub(/\bbasket\s+a\s+/i, "basket ")
          .strip
    end

    def strip_budget_phrases(ctx)
      ctx.to_s.gsub(/moins\s+de\s*\d+[\s€]*/i, " ")
            .gsub(/pas\s+plus\s+cher\s+que\s*\d+[\s€]*/i, " ")
            .gsub(/pas\s+plus\s+de\s*\d+[\s€]*/i, " ")
            .gsub(/autour\s+de\s*\d+[\s€]*/i, " ")
            .gsub(/au[-\s]?dessus\s+de\s*\d+[\s€]*/i, " ")
            .squeeze(" ")
            .strip
    end

    def price_refinement_message?(text)
      t = text.to_s
      t.match?(/\b(au[-\s]?dessus|à\s+partir|minimum|supérieur|moins\s+de|pas\s+plus|environ|autour)\b/i)
    end

    # Message court sans demande catalogue (évite de réinjecter l’ancien contexte prix / produit).
    def social_conversation_only?(raw)
      t = normalize_typos(raw.to_s.strip)
      return false if t.blank? || t.length >= 120

      return false if t.match?(/\b(chaussures?|baskets?|running|trail|jogging|catalogue|produits?|articles?|stock|rupture|commande|livraison|retour|échange|promo|réduction|code|panier|pointure|taille|couleur|sku)\b/i)
      return false if t.match?(/\b(€|eur)\b/i)
      return false if t.match?(/\d/)
      return false if t.match?(/\bORD-\d/i)

      t.match?(/\b(bonjour|salut|coucou|bonsoir|hey|hello|hi)\b/i) ||
        t.match?(/\b(merci|merci\s+beaucoup|thanks|thank\s+you)\b/i) ||
        t.match?(/ça\s+va|ca\s+va|comment\s+ça\s+va|comment\s+allez|vous\s+allez|tu\s+vas|vas[-\s]?tu|comment\s+tu\s+vas|ça\s+roule|ca\s+roule/i) ||
        t.match?(/\bsinon\s+(ça\s+va|ca\s+va|tu\s+vas|vous\s+allez)\b/i) ||
        t.match?(/\b(au\s+revoir|bye|à\s+bientôt|a\s+bientot|ciao)\b/i) ||
        t.match?(/\A\s*(ok|d'accord|dac|parfait|super|génial|géniale|nickel|niquel)\s*!?\s*\z/i) ||
        t.match?(/\A\s*(oui|non)\s*!?\s*\z/i) ||
        t.match?(/\A\s*(et\s+vous|et\s+toi|et\s+tu)\s*\?*\s*\z/i)
    end

    private

    def extract_first_amount(text, regex)
      m = text.match(regex)
      return nil unless m && m[1]

      m[1].to_i
    end

    def format_product_line(p)
      price = format("%.2f", p.price_cents.to_f / 100)
      stat = stock_label_fr(p.stock_status)
      "— #{p.name} (#{p.sku}) — #{price} € · #{stat} · #{p.category}"
    end

    def stock_label_fr(status)
      case status.to_s
      when "rupture" then "rupture"
      when "low_stock" then "stock limité"
      else "en stock"
      end
    end

    def format_money(cents)
      return if cents.nil?

      format("%.2f", cents.to_f / 100) + " €"
    end
  end
end
