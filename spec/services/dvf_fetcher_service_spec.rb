# frozen_string_literal: true

require "rails_helper"

RSpec.describe DvfFetcherService do
  let(:csv_sample) do
    <<~CSV
      id_mutation,date_mutation,nature_mutation,valeur_fonciere,code_commune,nom_commune,code_departement,type_local,surface_reelle_bati,nombre_pieces_principales,surface_terrain,longitude,latitude
      100,2024-06-15,Vente,250000,77108,Chelles,77,Maison,95,4,200,2.59,48.88
      100,2024-06-15,Vente,250000,77108,Chelles,77,Dépendance,10,,200,2.59,48.88
    CSV
  end

  let!(:chelles) do
    Commune.create!(
      insee_code: "77108",
      name: "Chelles",
      department: "77",
      region: "Île-de-France"
    )
  end

  describe ".call" do
    it "skip silencieux pour département exclu" do
      Commune.create!(insee_code: "57562", name: "X", department: "57", region: "Grand Est")
      r = described_class.call(insee_code: "57562", force: true)
      expect(r.success).to be true
      expect(r.skipped).to be true
      expect(r.inserted).to eq(0)
    end

    it "importe depuis data.gouv (HTTP stub) et dédoublonne par mutation" do
      allow(Date).to receive(:today).and_return(Date.new(2026, 4, 1))

      %w[2024 2025 2026].each do |y|
        stub_request(:get, "https://files.data.gouv.fr/geo-dvf/latest/csv/#{y}/communes/77/77108.csv")
          .to_return(
            status: (y == "2026" ? 200 : 404),
            body: (y == "2026" ? csv_sample : ""),
            headers: { "Content-Type" => "text/csv" }
          )
      end

      r = described_class.call(insee_code: "77108", force: true, years: 3)
      expect(r.success).to be true
      expect(r.inserted).to eq(1)
      expect(DvfTransaction.where(insee_code: "77108", id_mutation: "100").count).to eq(1)
      row = DvfTransaction.find_by!(id_mutation: "100", annee_source: 2026)
      expect(row.prix_m2).to eq(BigDecimal("2631.58"))
      expect(row.type_local).to eq("Maison")
    end

    it "divise la valeur foncière par la somme des surfaces habitation (multi-lots)" do
      allow(Date).to receive(:today).and_return(Date.new(2026, 4, 1))

      multi_csv = <<~CSV
        id_mutation,date_mutation,nature_mutation,valeur_fonciere,code_commune,nom_commune,code_departement,type_local,surface_reelle_bati,nombre_pieces_principales,surface_terrain,longitude,latitude
        200,2024-03-10,Vente,200000,77108,Chelles,77,Appartement,50,3,,2.59,48.88
        200,2024-03-10,Vente,200000,77108,Chelles,77,Appartement,30,2,,2.59,48.88
      CSV

      stub_request(:get, %r{https://files\.data\.gouv\.fr/geo-dvf/latest/csv/\d+/communes/77/77108\.csv})
        .to_return(status: 404, body: "")
      stub_request(:get, "https://files.data.gouv.fr/geo-dvf/latest/csv/2026/communes/77/77108.csv")
        .to_return(status: 200, body: multi_csv, headers: { "Content-Type" => "text/csv" })

      described_class.call(insee_code: "77108", force: true, years: 1)
      row = DvfTransaction.find_by!(id_mutation: "200", annee_source: 2026)
      expect(row.prix_m2).to eq(BigDecimal("2500"))
      expect(row.surface_reelle_bati).to eq(BigDecimal("80"))
    end
  end
end
