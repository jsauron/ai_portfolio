# frozen_string_literal: true

# Formatage texte des produits pour les réponses assistant.
# Duck-typed : attend des objets répondant à #sku, #name, #price_euros,
# #stock_quantity, #rupture?, #low_stock?, #week_revenue_cents,
# #week_units, #conversion_rate — aucune dépendance ActiveRecord.
module ProductPresenter
  extend self

  class LinePresenter < ApplicationPresenter
    def format_product_line
      "#{record.sku} — #{record.name} (#{sprintf('%.2f €', record.price_euros)}) — #{format_stock_segment}"
    end

    def format_stock_segment
      n = record.stock_quantity.to_i
      return "rupture de stock" if record.rupture?

      if record.low_stock?
        "stock limité (#{n} disponible#{n > 1 ? 's' : ''})"
      else
        "#{n} en stock"
      end
    end

    def format_weekly_top_line(rank)
      ca_euros = record.week_revenue_cents.to_f / 100
      conv_pct = record.conversion_rate.to_f * 100
      "#{rank}) #{record.sku} — #{record.name} : #{sprintf('%.2f €', ca_euros)} de CA cette semaine, " \
        "#{record.week_units} unités vendues, taux de conversion #{sprintf('%.1f', conv_pct)} %"
    end
  end

  def format_product_line(product)
    LinePresenter.new(product).format_product_line
  end

  def format_stock_segment(product)
    LinePresenter.new(product).format_stock_segment
  end

  def format_weekly_top_line(product, rank)
    LinePresenter.new(product).format_weekly_top_line(rank)
  end
end
