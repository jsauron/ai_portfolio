# frozen_string_literal: true

require "rails_helper"

RSpec.describe CatalogQueryService do
  describe ".catalog_products_plain" do
    it "returns all products ordered by category then name" do
      create(:catalog_product, category: "Textile", name: "Hoodie Trail", price_cents: 6900, stock_quantity: 10)
      create(:catalog_product, category: "Chaussures", name: "Aero Run", price_cents: 12900, stock_quantity: 8)
      create(:catalog_product, category: "Chaussures", name: "Bolt Road", price_cents: 9900, stock_quantity: 15)

      result = described_class.catalog_products_plain
      lines = result.split("\n")

      expect(lines.size).to eq(3)
      expect(lines[0]).to include("Aero Run")
      expect(lines[1]).to include("Bolt Road")
      expect(lines[2]).to include("Hoodie Trail")
    end

    it "returns fallback message when no products exist" do
      expect(described_class.catalog_products_plain).to eq("Catalogue non disponible.")
    end
  end

  describe ".catalog_search" do
    before do
      create(:catalog_product, name: "Aero Trail", category: "Chaussures", style_tags: "trail, running", price_cents: 12900, stock_quantity: 10)
      create(:catalog_product, name: "Urban Hoodie", category: "Textile", style_tags: "urban, casual", price_cents: 5900, stock_quantity: 5)
      create(:catalog_product, name: "Recovery Road", category: "Chaussures", style_tags: "running, road, recovery", price_cents: 8900, stock_quantity: 20)
    end

    it "returns 'Aucun produit trouvé.' for blank query" do
      expect(described_class.catalog_search("")).to eq("Aucun produit trouvé.")
    end

    it "filters by keyword in name or style_tags" do
      result = described_class.catalog_search("trail")
      expect(result).to include("Aero Trail")
      expect(result).not_to include("Urban Hoodie")
    end

    it "filters by shoe category when chaussures is mentioned" do
      result = described_class.catalog_search("chaussures")
      expect(result).to include("Aero Trail")
      expect(result).to include("Recovery Road")
      expect(result).not_to include("Urban Hoodie")
    end

    it "filters by max price with 'moins de X €'" do
      result = described_class.catalog_search("chaussures moins de 100 €")
      expect(result).to include("Recovery Road")
      expect(result).not_to include("Aero Trail")
    end

    it "includes a shoe priced at 69.90 euros for 'moins de 70 €'" do
      create(
        :catalog_product,
        name: "LumeRun Entry",
        category: "Chaussures",
        style_tags: "running, road",
        price_cents: 6990,
        stock_quantity: 8
      )

      result = described_class.catalog_search("chaussures pour couriir moins de 70 €")
      expect(result).to include("LumeRun Entry")
      expect(result).to include("69.90 €")
    end

    it "returns 'Aucun produit ne correspond' when nothing matches" do
      result = described_class.catalog_search("motocyclette thermique")
      expect(result).to eq("Aucun produit ne correspond à cette recherche.")
    end

    it "respects only_in_stock filter" do
      create(:catalog_product, :rupture, name: "Dead Stock Shoe", category: "Chaussures", style_tags: "road", price_cents: 7000)

      result = described_class.catalog_search("chaussures", only_in_stock: true)
      expect(result).not_to include("Dead Stock Shoe")
    end
  end

  describe ".stock_outages" do
    it "returns only ruptured and low-stock products" do
      create(:catalog_product, :rupture, name: "Épuisé Pro")
      create(:catalog_product, :low_stock, name: "Presque Vide", stock_quantity: 2)
      create(:catalog_product, name: "Bien Stocké", stock_quantity: 30)

      result = described_class.stock_outages
      expect(result).to include("Épuisé Pro")
      expect(result).to include("rupture de stock")
      expect(result).to include("Presque Vide")
      expect(result).to include("stock limité")
      expect(result).not_to include("Bien Stocké")
    end

    it "shows ruptures before low-stock products" do
      create(:catalog_product, :rupture, name: "Rupture A", category: "Accessoires")
      create(:catalog_product, :low_stock, name: "Low B", category: "Accessoires", stock_quantity: 3)

      lines = described_class.stock_outages.split("\n")
      rupture_idx = lines.index { |l| l.include?("Rupture A") }
      low_idx     = lines.index { |l| l.include?("Low B") }

      expect(rupture_idx).to be < low_idx
    end

    it "returns a reassuring message when everything is in stock" do
      create(:catalog_product, name: "Tout Va Bien", stock_quantity: 50)

      expect(described_class.stock_outages).to eq("Tous les produits sont en stock suffisant.")
    end
  end

  describe ".weekly_top_products" do
    it "returns the top 3 products by revenue" do
      create(:catalog_product, name: "Top 1", week_revenue_cents: 50_000, week_units: 10)
      create(:catalog_product, name: "Top 2", week_revenue_cents: 30_000, week_units: 8)
      create(:catalog_product, name: "Top 3", week_revenue_cents: 20_000, week_units: 5)
      create(:catalog_product, name: "Flop", week_revenue_cents: 1_000, week_units: 1)

      result = described_class.weekly_top_products
      expect(result).to include("Top 1")
      expect(result).to include("Top 2")
      expect(result).to include("Top 3")
      expect(result).not_to include("Flop")
    end

    it "returns a message when no products exist" do
      expect(described_class.weekly_top_products).to eq("Aucun produit en base pour le classement.")
    end
  end

  describe ".catalog_overview_for_llm" do
    it "limits the number of lines returned" do
      5.times { create(:catalog_product) }

      result = described_class.catalog_overview_for_llm(3)
      expect(result.split("\n").size).to eq(3)
    end
  end
end
