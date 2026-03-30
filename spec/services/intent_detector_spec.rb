# frozen_string_literal: true

require "rails_helper"

RSpec.describe IntentDetector do
  describe ".social_conversation_only?" do
    it "returns true for a simple greeting" do
      expect(described_class.social_conversation_only?("bonjour")).to be true
    end

    it "returns true for 'merci'" do
      expect(described_class.social_conversation_only?("merci")).to be true
    end

    it "returns true for 'au revoir'" do
      expect(described_class.social_conversation_only?("au revoir")).to be true
    end

    it "returns true for 'ça va ?'" do
      expect(described_class.social_conversation_only?("ça va ?")).to be true
    end

    it "returns false for a business query" do
      expect(described_class.social_conversation_only?("chaussures running")).to be false
    end

    it "returns false for an order tracking query" do
      expect(described_class.social_conversation_only?("Où est ma commande ORD-2024-1042 ?")).to be false
    end

    it "returns false for blank input" do
      expect(described_class.social_conversation_only?("")).to be false
    end

    it "returns false for a long non-business message (>= 120 chars)" do
      long_social = "bonjour " * 20
      expect(described_class.social_conversation_only?(long_social)).to be false
    end
  end

  describe ".business_related_message?" do
    it "returns true for a product query" do
      expect(described_class.business_related_message?("je cherche des chaussures running")).to be true
    end

    it "returns true for an order number" do
      expect(described_class.business_related_message?("suivi ORD-2024-1042")).to be true
    end

    it "returns true for a price query" do
      expect(described_class.business_related_message?("moins de 100 €")).to be true
    end

    it "returns true for stock-related text" do
      expect(described_class.business_related_message?("rupture de stock")).to be true
    end

    it "returns false for a simple greeting" do
      expect(described_class.business_related_message?("bonjour")).to be false
    end

    it "returns false for unrelated text" do
      expect(described_class.business_related_message?("quel temps fait-il")).to be false
    end
  end

  describe ".stock_outage_intent?" do
    it "returns true for 'rupture de stock'" do
      expect(described_class.stock_outage_intent?("rupture de stock")).to be true
    end

    it "returns true for 'ruptures'" do
      expect(described_class.stock_outage_intent?("quelles sont les ruptures ?")).to be true
    end

    it "returns true for 'stock faible'" do
      expect(described_class.stock_outage_intent?("produits en stock faible")).to be true
    end

    it "returns false for a greeting" do
      expect(described_class.stock_outage_intent?("bonjour")).to be false
    end

    it "returns false for a generic product search" do
      expect(described_class.stock_outage_intent?("chaussures running")).to be false
    end
  end

  describe ".catalog_search_intent?" do
    it "returns true for 'je cherche un produit'" do
      expect(described_class.catalog_search_intent?("je cherche un produit")).to be true
    end

    it "returns true for 'recherche chaussures trail'" do
      expect(described_class.catalog_search_intent?("recherche chaussures trail")).to be true
    end

    it "returns true for a focused product search with price" do
      expect(described_class.catalog_search_intent?("chaussures running moins de 100 €")).to be true
    end

    it "returns false for a greeting" do
      expect(described_class.catalog_search_intent?("bonjour")).to be false
    end

    it "returns false for a full catalog list intent" do
      expect(described_class.catalog_search_intent?("montre-moi le catalogue complet")).to be false
    end
  end

  describe ".outfit_intent?" do
    it "returns true for 'tenue running'" do
      expect(described_class.outfit_intent?("je veux une tenue running")).to be true
    end

    it "returns true for 'outfit weekend'" do
      expect(described_class.outfit_intent?("un outfit pour le weekend")).to be true
    end

    it "returns false for a simple product search" do
      expect(described_class.outfit_intent?("chaussures trail")).to be false
    end
  end

  describe ".weekly_top_intent?" do
    it "returns true for 'top ventes de la semaine'" do
      expect(described_class.weekly_top_intent?("top ventes de la semaine")).to be true
    end

    it "returns true for 'meilleurs produits semaine'" do
      expect(described_class.weekly_top_intent?("meilleurs produits semaine")).to be true
    end

    it "returns false for unrelated text" do
      expect(described_class.weekly_top_intent?("bonjour")).to be false
    end
  end

  describe ".catalog_full_list_intent?" do
    it "returns true for 'montre-moi le catalogue'" do
      expect(described_class.catalog_full_list_intent?("montre-moi le catalogue")).to be true
    end

    it "returns true for 'tous les produits'" do
      expect(described_class.catalog_full_list_intent?("tous les produits")).to be true
    end

    it "returns false for a specific search" do
      expect(described_class.catalog_full_list_intent?("chaussures running")).to be false
    end
  end

  describe ".topic_switch_message?" do
    it "returns true for a stock outage query" do
      expect(described_class.topic_switch_message?("rupture de stock")).to be true
    end

    it "returns true for a catalog search" do
      expect(described_class.topic_switch_message?("je cherche des baskets trail")).to be true
    end

    it "returns false for a greeting" do
      expect(described_class.topic_switch_message?("bonjour")).to be false
    end
  end

  describe ".price_refinement_message?" do
    it "returns true for a price constraint" do
      expect(described_class.price_refinement_message?("moins de 80 €")).to be true
    end

    it "returns false for text without price" do
      expect(described_class.price_refinement_message?("bonjour")).to be false
    end
  end
end
