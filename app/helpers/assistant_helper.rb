module AssistantHelper
  def catalog_stock_label(status)
    case status.to_s
    when "rupture" then "Rupture"
    when "low_stock" then "Stock limité"
    else "En stock"
    end
  end

  def catalog_product_delete_confirm_message(product)
    lines = product.demo_order_items.includes(:demo_order)
    if lines.empty?
      "Retirer ce produit du catalogue ?"
    else
      nums = lines.map { |li| li.demo_order.order_number }.uniq.join(", ")
      "Ce produit figure sur #{lines.size} ligne(s) de commande (#{nums}). Les stocks seront réintégrés et les commandes vides supprimées. Continuer ?"
    end
  end
end
