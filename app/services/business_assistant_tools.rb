# frozen_string_literal: true

# Façade rétro-compatible pour l'agent e-commerce.
# Délègue vers : IntentDetector, ToolRouter, CatalogProducts::TextFormatter,
# Orders::OrderQuery, ResponseFormatter, TextNormalizer, ProductPresenter.
#
# Toutes les méthodes sont @deprecated — migrer les appelants vers
# les services dédiés puis supprimer cette classe.
class BusinessAssistantTools
  TOOL_LINE   = ToolRouter::TOOL_LINE
  MARGIN_AROUND = 20 * 100
  CATALOG_SEARCH_STOP_WORDS = CatalogProducts::SearchQuery::STOP_WORDS

  class << self
    # --- TextNormalizer ------------------------------------------------

    # @deprecated Use TextNormalizer.normalize_typos
    def normalize_typos(text)      = TextNormalizer.normalize_typos(text)

    # @deprecated Use TextNormalizer.strip_budget_phrases
    def strip_budget_phrases(text)  = TextNormalizer.strip_budget_phrases(text)

    # --- IntentDetector ------------------------------------------------

    # @deprecated Use IntentDetector.social_conversation_only?
    def social_conversation_only?(text)  = IntentDetector.social_conversation_only?(text)

    # @deprecated Use IntentDetector.business_related_message?
    def business_related_message?(text)  = IntentDetector.business_related_message?(text)

    # @deprecated Use IntentDetector.social_greeting_message?
    def social_greeting_message?(text)   = IntentDetector.social_greeting_message?(text)

    # @deprecated Use IntentDetector.social_thanks_message?
    def social_thanks_message?(text)     = IntentDetector.social_thanks_message?(text)

    # @deprecated Use IntentDetector.social_farewell_message?
    def social_farewell_message?(text)   = IntentDetector.social_farewell_message?(text)

    # @deprecated Use IntentDetector.social_wellbeing_message?
    def social_wellbeing_message?(text)  = IntentDetector.social_wellbeing_message?(text)

    # @deprecated Use IntentDetector.casual_conversation_message?
    def casual_conversation_message?(text) = IntentDetector.casual_conversation_message?(text)

    # @deprecated Use IntentDetector.catalog_full_list_intent?
    def catalog_full_list_intent?(text)  = IntentDetector.catalog_full_list_intent?(text)

    # @deprecated Use IntentDetector.focused_product_search?
    def focused_product_search?(text)    = IntentDetector.focused_product_search?(text)

    # @deprecated Use IntentDetector.catalog_search_intent?
    def catalog_search_intent?(text)     = IntentDetector.catalog_search_intent?(text)

    # @deprecated Use IntentDetector.outfit_intent?
    def outfit_intent?(text)             = IntentDetector.outfit_intent?(text)

    # @deprecated Use IntentDetector.stock_outage_intent?
    def stock_outage_intent?(text)       = IntentDetector.stock_outage_intent?(text)

    # @deprecated Use IntentDetector.weekly_top_intent?
    def weekly_top_intent?(text)         = IntentDetector.weekly_top_intent?(text)

    # @deprecated Use IntentDetector.topic_switch_message?
    def topic_switch_message?(text)      = IntentDetector.topic_switch_message?(text)

    # @deprecated Use IntentDetector.price_refinement_message?
    def price_refinement_message?(text)  = IntentDetector.price_refinement_message?(text)

    # --- ToolRouter ----------------------------------------------------

    # @deprecated Use ToolRouter.enhance
    def enhance(user_message:, merged_message:, ai_reply:)
      ToolRouter.enhance(user_message: user_message, merged_message: merged_message, ai_reply: ai_reply)
    end

    # @deprecated Use ToolRouter.prefetch_tool_bundle
    def prefetch_tool_bundle(user_message, merged_message)
      ToolRouter.prefetch_tool_bundle(user_message, merged_message)
    end

    # @deprecated Use ToolRouter.tool_bundle_from_llm_reply
    def tool_bundle_from_llm_reply(ai_reply, merged_message, user_message)
      ToolRouter.tool_bundle_from_llm_reply(ai_reply, merged_message, user_message)
    end

    # @deprecated Use ToolRouter.pick_tool_pair
    def pick_tool_pair(tools, merged_message, user_message: "")
      ToolRouter.pick_tool_pair(tools, merged_message, user_message: user_message)
    end

    # @deprecated Use ToolRouter.heuristic_tool
    def heuristic_tool(merged, user_message: "")
      ToolRouter.heuristic_tool(merged, user_message: user_message)
    end

    # @deprecated Use ToolRouter.run_tool
    def run_tool(name, arg, merged_message: nil)
      ToolRouter.run_tool(name, arg, merged_message: merged_message)
    end

    # @deprecated Use ToolRouter.register_tool
    def register_tool(name, &block)
      ToolRouter.register_tool(name, &block)
    end

    # @deprecated Use ToolRouter.dynamic_tools
    def dynamic_tools = ToolRouter.dynamic_tools

    # --- ResponseFormatter ---------------------------------------------

    # @deprecated Use ResponseFormatter.sanitize_plain_reply
    def sanitize_plain_reply(text)  = ResponseFormatter.sanitize_plain_reply(text)

    # @deprecated Use ResponseFormatter.synthesis_fallback
    def synthesis_fallback(tool_name, user_message, data_block)
      ResponseFormatter.synthesis_fallback(tool_name, user_message, data_block)
    end

    # @deprecated Use ResponseFormatter.merge_ai_prefix_with_tool_body
    def merge_ai_prefix_with_tool_body(ai_reply, tool_name, tool_body, user_message)
      ResponseFormatter.merge_ai_prefix_with_tool_body(ai_reply, tool_name, tool_body, user_message)
    end

    # @deprecated Use ResponseFormatter.catalog_search_fallback_intro
    def catalog_search_fallback_intro(user_message)
      ResponseFormatter.catalog_search_fallback_intro(user_message)
    end

    # @deprecated Use ResponseFormatter.social_fallback_reply
    def social_fallback_reply(text) = ResponseFormatter.social_fallback_reply(text)

    # @deprecated Use ResponseFormatter.llm_social_reply_ill_fitted_to_user?
    def llm_social_reply_ill_fitted_to_user?(user_message, ai_plain_text)
      ResponseFormatter.llm_social_reply_ill_fitted_to_user?(user_message, ai_plain_text)
    end

    # @deprecated Use ResponseFormatter.llm_context_for_prompt
    def llm_context_for_prompt(session_catalog_ctx: nil, max_catalog_lines: 45, max_orders: 10)
      ResponseFormatter.llm_context_for_prompt(
        session_catalog_ctx: session_catalog_ctx,
        max_catalog_lines: max_catalog_lines,
        max_orders: max_orders
      )
    end

    # --- CatalogProducts::TextFormatter --------------------------------

    # @deprecated Use CatalogProducts::TextFormatter.catalog_overview_for_llm
    def catalog_overview_for_llm(max_lines) = CatalogProducts::TextFormatter.catalog_overview_for_llm(max_lines)

    # @deprecated Use CatalogProducts::TextFormatter.catalog_products_plain
    def catalog_products_plain = CatalogProducts::TextFormatter.catalog_products_plain

    # @deprecated Use CatalogProducts::TextFormatter.catalog_search
    def catalog_search(query, only_in_stock: false)
      CatalogProducts::TextFormatter.catalog_search(query, only_in_stock: only_in_stock)
    end

    # @deprecated Use CatalogProducts::TextFormatter.outfit_from_context
    def outfit_from_context(arg, merged_message: nil)
      CatalogProducts::TextFormatter.outfit_from_context(arg, merged_message: merged_message)
    end

    # @deprecated Use CatalogProducts::TextFormatter.weekly_top_products
    def weekly_top_products = CatalogProducts::TextFormatter.weekly_top_products

    # @deprecated Use CatalogProducts::TextFormatter.stock_outages
    def stock_outages = CatalogProducts::TextFormatter.stock_outages

    # --- Orders::OrderQuery --------------------------------------------

    # @deprecated Use Orders::OrderQuery.order_status
    def order_status(order_number) = Orders::OrderQuery.order_status(order_number)

    # @deprecated Use Orders::OrderQuery.order_history_context_for_llm
    def order_history_context_for_llm(max_rows) = Orders::OrderQuery.order_history_context_for_llm(max_rows)

    # --- ProductPresenter ----------------------------------------------

    # @deprecated Use ProductPresenter.format_product_line
    def format_product_line(product) = ProductPresenter.format_product_line(product)

    # @deprecated Use ProductPresenter.format_stock_segment
    def format_stock_segment(product) = ProductPresenter.format_stock_segment(product)

    # @deprecated Use ProductPresenter.format_weekly_top_line
    def format_weekly_top_line(product, rank) = ProductPresenter.format_weekly_top_line(product, rank)
  end
end
