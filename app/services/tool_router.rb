# frozen_string_literal: true

# Orchestration : détection d'intention → choix d'outil → exécution → formatage.
# Point d'entrée public appelé par AssistantController.
# Dépendances : IntentDetector, CatalogProducts::TextFormatter, Orders::OrderQuery, ResponseFormatter.
class ToolRouter
  TOOL_LINE = /TOOL:(\w+)\(([^)]*)\)/i

  class << self
    include TextNormalizer

    # -------------------------
    # API publique
    # -------------------------

    def enhance(user_message:, merged_message:, ai_reply:)
      reply = ai_reply.to_s
      u = user_message.to_s.strip

      if IntentDetector.social_conversation_only?(u)
        text_only = reply.gsub(TOOL_LINE, "").strip
        if text_only.present? && !ResponseFormatter.llm_social_reply_ill_fitted_to_user?(u, text_only)
          return ResponseFormatter.sanitize_plain_reply(text_only)
        end

        return ResponseFormatter.sanitize_plain_reply(ResponseFormatter.social_fallback_reply(u))
      end

      merged = normalize_typos(merged_message.to_s)
      tools = reply.scan(TOOL_LINE)

      if tools.any?
        pair = pick_tool_pair(tools, merged, user_message: u)
        if pair
          name, arg = pair
          arg = arg.to_s.strip.gsub(/^["']|["']$/, "")
          body = run_tool(name, arg, merged_message: merged)
          out = ResponseFormatter.merge_ai_prefix_with_tool_body(reply, name, body, u)
          return ResponseFormatter.sanitize_plain_reply(out)
        end
      end

      heuristic = heuristic_tool(merged, user_message: u)
      if heuristic
        body = run_tool(heuristic[:name], heuristic[:arg], merged_message: merged)
        out = ResponseFormatter.merge_ai_prefix_with_tool_body(reply, heuristic[:name], body, u)
        return ResponseFormatter.sanitize_plain_reply(out)
      end

      ResponseFormatter.sanitize_plain_reply(reply)
    end

    def prefetch_tool_bundle(user_message, merged_message)
      return nil if IntentDetector.social_conversation_only?(user_message.to_s.strip)

      m = normalize_typos(merged_message.to_s)
      u = user_message.to_s.strip
      h = heuristic_tool(m, user_message: u)
      return nil unless h

      body = run_tool(h[:name], h[:arg], merged_message: m)
      { name: h[:name], arg: h[:arg], body: body }
    end

    def tool_bundle_from_llm_reply(ai_reply, merged_message, user_message)
      return nil if IntentDetector.social_conversation_only?(user_message.to_s.strip)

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

    def register_tool(name, &block)
      raise ArgumentError, "bloc requis" unless block

      dynamic_tools[name.to_s.downcase] = block
    end

    def dynamic_tools
      @dynamic_tools ||= {}
    end

    # -------------------------
    # Routing interne
    # -------------------------

    def pick_tool_pair(tools, merged_message, user_message: "")
      return nil if tools.blank?
      m = normalize_typos(merged_message.to_s)
      usr = normalize_typos(user_message.to_s)
      downed = tools.map { |n, a| [ n.downcase, a.to_s.strip.gsub(/^["']|["']$/, "") ] }

      if usr.present? && IntentDetector.stock_outage_intent?(usr)
        found = downed.find { |(n, _)| n == "stock_outages" }
        return found if found
        return nil
      end

      if usr.present? && IntentDetector.weekly_top_intent?(usr)
        found = downed.find { |(n, _)| n == "weekly_top_products" }
        return found if found
        return nil
      end

      if usr.present? && (num = usr[/\bORD-\d{4}-\d+\b/i])
        found = downed.find { |(n, _)| n == "order_status" }
        return [ found[0], num ] if found
        return nil
      end

      if usr.present? && IntentDetector.focused_product_search?(usr)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found
        return nil
      end

      if usr.present? && IntentDetector.outfit_intent?(usr)
        found = downed.find { |(n, _)| n == "outfit_recommendation" }
        return found if found
        return nil
      end

      if usr.present? && IntentDetector.catalog_full_list_intent?(usr)
        found = downed.find { |(n, _)| n == "catalog_products" }
        return found if found
        return nil
      end

      if usr.present? && IntentDetector.catalog_search_intent?(usr)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found
        return nil
      end

      if (num = m[/\bORD-\d{4}-\d+\b/i])
        found = downed.find { |(n, _)| n == "order_status" }
        return found if found
      end

      if IntentDetector.catalog_full_list_intent?(m)
        found = downed.find { |(n, _)| n == "catalog_products" }
        return found if found
      end

      if IntentDetector.catalog_search_intent?(m)
        found = downed.find { |(n, _)| n == "catalog_search" }
        return found if found
      end

      return downed.first if IntentDetector.business_related_message?(usr) || IntentDetector.business_related_message?(m)

      nil
    end

    def heuristic_tool(merged, user_message: "")
      u = normalize_typos(user_message.to_s)
      t = normalize_typos(merged.to_s)

      if u.present?
        return { name: "stock_outages", arg: nil } if IntentDetector.stock_outage_intent?(u)
        return { name: "weekly_top_products", arg: nil } if IntentDetector.weekly_top_intent?(u)
        if (num = u[/\bORD-\d{4}-\d+\b/i])
          return { name: "order_status", arg: num }
        end
        return { name: "catalog_search", arg: u } if IntentDetector.focused_product_search?(u)
        return { name: "outfit_recommendation", arg: nil } if IntentDetector.outfit_intent?(u)
        return { name: "catalog_products", arg: nil } if IntentDetector.catalog_full_list_intent?(u)
        return { name: "catalog_search", arg: u } if IntentDetector.catalog_search_intent?(u)
      end

      if (num = t[/\bORD-\d{4}-\d+\b/i])
        { name: "order_status", arg: num }
      elsif IntentDetector.stock_outage_intent?(t)
        { name: "stock_outages", arg: nil }
      elsif IntentDetector.weekly_top_intent?(t)
        { name: "weekly_top_products", arg: nil }
      elsif IntentDetector.focused_product_search?(t)
        { name: "catalog_search", arg: t }
      elsif IntentDetector.outfit_intent?(t)
        { name: "outfit_recommendation", arg: nil }
      elsif IntentDetector.catalog_full_list_intent?(t)
        { name: "catalog_products", arg: nil }
      elsif IntentDetector.catalog_search_intent?(t)
        { name: "catalog_search", arg: t }
      end
    end

    def run_tool(name, arg, merged_message: nil)
      key = name.to_s.downcase
      if (handler = dynamic_tools[key])
        return handler.call(arg: arg, merged_message: merged_message)
      end

      case key
      when "order_status"
        Orders::OrderQuery.order_status(arg.presence || "")
      when "stock_outages"
        CatalogProducts::TextFormatter.stock_outages
      when "weekly_top_products"
        CatalogProducts::TextFormatter.weekly_top_products
      when "catalog_products"
        CatalogProducts::TextFormatter.catalog_products_plain
      when "catalog_search"
        combined = [ merged_message, arg ].compact.map { |s| s.to_s.strip }.reject(&:blank?).join(" ").squish
        only_in_stock = combined.downcase.match?(/\b(stock|disponible|en stock)\b/)
        CatalogProducts::TextFormatter.catalog_search(combined.presence || "", only_in_stock: only_in_stock)
      when "outfit_recommendation"
        CatalogProducts::TextFormatter.outfit_from_context(arg, merged_message: merged_message)
      else
        "Outil inconnu : #{name}"
      end
    end
  end
end
