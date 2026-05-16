# frozen_string_literal: true

# Compat wrapper to preserve existing callers.
# Actual catalog text/query orchestration now lives in CatalogProducts::TextFormatter.
class CatalogQueryService
  class << self
    def catalog_products_plain
      CatalogProducts::TextFormatter.catalog_products_plain
    end

    def catalog_search(query, only_in_stock: false)
      CatalogProducts::TextFormatter.catalog_search(query, only_in_stock: only_in_stock)
    end

    def outfit_from_context(arg, merged_message: nil)
      CatalogProducts::TextFormatter.outfit_from_context(arg, merged_message: merged_message)
    end

    def weekly_top_products
      CatalogProducts::TextFormatter.weekly_top_products
    end

    def stock_outages
      CatalogProducts::TextFormatter.stock_outages
    end

    def catalog_overview_for_llm(max_lines)
      CatalogProducts::TextFormatter.catalog_overview_for_llm(max_lines)
    end
  end
end
