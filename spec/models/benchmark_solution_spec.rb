# frozen_string_literal: true

require "rails_helper"

RSpec.describe BenchmarkSolution, type: :model do
  describe ".find_or_create_by_name" do
    it "résout un alias existant sans créer de doublon" do
      create(:benchmark_solution, name: "Adobe Commerce", slug: "adobe-commerce", aliases: [ "Magento 2" ])

      expect do
        found = described_class.find_or_create_by_name("Magento 2")
        expect(found.name).to eq("Adobe Commerce")
      end.not_to change(described_class, :count)
    end

    it "crée une entrée avec slug auto-généré si inconnu" do
      expect do
        s = described_class.find_or_create_by_name("Nouvelle Plateforme X")
        expect(s.slug).to eq("nouvelle-plateforme-x")
      end.to change(described_class, :count).by(1)
    end
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:slug) }
  end
end
