# frozen_string_literal: true

# Compat wrapper to preserve existing callers.
# Actual query logic now lives in Orders::OrderQuery (app/queries/orders/order_query.rb).
class OrderQueryService
  class << self
    def order_status(order_number)
      Orders::OrderQuery.order_status(order_number)
    end

    def order_history_context_for_llm(max_rows)
      Orders::OrderQuery.order_history_context_for_llm(max_rows)
    end
  end
end
