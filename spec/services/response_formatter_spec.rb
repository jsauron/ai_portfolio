# frozen_string_literal: true

require "rails_helper"

RSpec.describe ResponseFormatter do
  describe ".catalog_search_reply" do
    it "presents matching products without contradicting the budget" do
      data = "CH-123 — LumeRun Entry (69.90 €) — 8 en stock"

      reply = described_class.catalog_search_reply("je cherche des chaussures pour courir à moins de 70€", data)

      expect(reply).to include("J'ai trouvé un article qui correspond")
      expect(reply).to include("LumeRun Entry")
      expect(reply).to include("69.90 €")
      expect(reply).not_to match(/aucun|au-dessus|dépasse/i)
    end

    it "uses a no-result intro only when the tool has no match" do
      reply = described_class.catalog_search_reply("chaussures moins de 50 €", "Aucun produit ne correspond à cette recherche.")

      expect(reply).to include("Je n'ai pas trouvé d'article correspondant")
      expect(reply).to include("Aucun produit ne correspond")
    end
  end
end
