# frozen_string_literal: true

module Orders
  class OrderQuery < BaseQuery
    class << self
      def order_status(order_number)
        new.order_status(order_number)
      end

      def order_history_context_for_llm(max_rows)
        new.order_history_context_for_llm(max_rows)
      end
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

    def order_history_context_for_llm(max_rows)
      return "Aucune commande en base." if DemoOrder.none?

      n = [ max_rows.to_i, 1 ].max
      DemoOrder.includes(demo_order_items: :catalog_product).order(created_at: :desc).limit(n).map do |o|
        pieces = o.demo_order_items.map { |li| "#{li.catalog_product.sku} ×#{li.quantity}" }
        sku_part = pieces.presence&.join(", ") || "(aucune ligne)"
        eta = o.eta&.strftime("%d/%m/%Y") || "non précisée"
        "• #{o.order_number} — #{o.status} — #{o.destination_city} — livraison visée #{eta} — #{sku_part}"
      end.join("\n")
    end
  end
end
