# frozen_string_literal: true

module AssistantHelper
  def catalog_style_tag_tokens(style_tags)
    style_tags.to_s.split(/[,\n;]+/).map(&:strip).reject(&:blank?)
  end

  def catalog_stock_label(status)
    case status.to_s
    when "rupture" then "Rupture"
    when "low_stock" then "Stock limité"
    else "En stock"
    end
  end

  # Libellés français pour le formulaire « Ajouter une commande » (radios statut).
  def demo_order_status_choice_label(status)
    {
      "expedie" => "Expédié",
      "en_route" => "En route",
      "prepare" => "En préparation",
      "livre" => "Livré"
    }.fetch(status.to_s, status.to_s)
  end

  # Modificateur CSS pour pastilles de statut commande (cohérent avec les seeds / valeurs libres).
  def demo_order_status_modifier(status)
    return "other" if status.blank?

    case status.to_s.downcase.strip
    when "expedie", "expédié", "livre", "livré" then "shipped"
    when "en_route", "en route" then "transit"
    when "prepare", "préparation", "en_attente" then "prep"
    else "other"
    end
  end

  def catalog_product_delete_confirm_message(product)
    lines = product.demo_order_items.includes(:demo_order)
    if lines.empty?
      "Retirer ce produit du catalogue ?"
    else
      nums = lines.map { |li| li.demo_order.order_number }.uniq.join(", ")
      "Ce produit figure sur #{lines.size} ligne(s) de commande (#{nums}). Les stocks seront modifiés et les commandes vides supprimées. Continuer ?"
    end
  end
end
