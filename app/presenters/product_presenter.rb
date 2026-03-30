# frozen_string_literal: true

# Formatage texte des produits pour les réponses assistant.
# Duck-typed : attend des objets répondant à #sku, #name, #price_euros,
# #stock_quantity, #rupture?, #low_stock?, #week_revenue_cents,
# #week_units, #conversion_rate — aucune dépendance ActiveRecord.
module ProductPresenter
  extend self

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
