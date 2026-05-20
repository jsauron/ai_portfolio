# frozen_string_literal: true

if ActiveRecord::Base.connection.data_source_exists?("benchmark_solutions")
  load Rails.root.join("db/seeds/benchmark_solutions.rb")
end

if ActiveRecord::Base.connection.data_source_exists?("communes")
  load Rails.root.join("db/seeds/communes.rb")
end

Project.find_or_create_by!(title: "AI Shopping Assistant") do |p|
  p.description = "Assistant e-commerce avec IA"
  p.content = "Démonstration d'un assistant shopping intelligent basé sur un LLM, avec recommandations produits, vérification de stock et suivi de commandes en temps réel."
end

Project.find_or_create_by!(title: "Benchmark Ecommerce") do |p|
  p.description = "Comparaison de solutions e-commerce pour cadrage projet"
  p.content = "Assistant IA permettant de benchmarker les principales solutions e-commerce (Shopify, Magento, Salesforce Commerce Cloud) afin de cadrer en amont un projet de refonte ou de création de site marchand."
end

Project.find_or_create_by!(title: "Urban Assist") do |p|
  p.description = "Assistant IA pour analyser le marché immobilier français à partir des données DVF."
  p.content = "Posez vos questions en langage naturel : l’assistant interroge une base PostgreSQL alimentée par les transactions DVF, et le LLM synthétise des réponses lisibles avec cartes communes et favoris."
end

Project.find_or_create_by!(title: "CinéMap") do |p|
  p.description = "Cartographie interactive des sorties cinéma par année, avec disponibilité streaming en France."
  p.content = "Import TMDB par année de sortie, géolocalisation par pays de production sur un globe Mapbox, clusters et popups avec affiches et liens Netflix, Prime Video, Disney+, Apple TV+ et HBO Max."
end

DemoOrderItem.delete_all
DemoOrder.delete_all
CatalogProduct.delete_all

products = [
  {
    sku: "CH-LM-EN",
    name: "LumeRun Entry",
    category: "Chaussures",
    price_cents: 6990,
    stock_quantity: 29,
    week_revenue_cents: 48_900,
    week_units: 42,
    conversion_rate: 0.048,
    style_tags: "running,road,entry"
  },
  {
    sku: "CH-ZF-RC",
    name: "ZenFoam Recovery",
    category: "Chaussures",
    price_cents: 11_900,
    stock_quantity: 15,
    week_revenue_cents: 92_000,
    week_units: 28,
    conversion_rate: 0.032,
    style_tags: "running,recovery,comfort"
  },
  {
    sku: "CH-AS-PRO3",
    name: "AeroStride Pro 3",
    category: "Chaussures",
    price_cents: 15_990,
    stock_quantity: 0,
    week_revenue_cents: 31_000,
    week_units: 6,
    conversion_rate: 0.021,
    style_tags: "running,performance,carbon"
  },
  {
    sku: "TB-FR-WN",
    name: "FlexRun Tight Winter",
    category: "Textile bas",
    price_cents: 7450,
    stock_quantity: 5,
    week_revenue_cents: 24_000,
    week_units: 18,
    conversion_rate: 0.055,
    style_tags: "running,winter,tight"
  },
  {
    sku: "TH-PK-HD",
    name: "PulseKnit Hoodie",
    category: "Textile haut",
    price_cents: 6900,
    stock_quantity: 23,
    week_revenue_cents: 38_000,
    week_units: 24,
    conversion_rate: 0.041,
    style_tags: "running,hoodie,midlayer"
  },
  {
    sku: "AC-CP-20",
    name: "CityPack 20L",
    category: "Accessoires",
    price_cents: 4200,
    stock_quantity: 32,
    week_revenue_cents: 12_000,
    week_units: 14,
    conversion_rate: 0.028,
    style_tags: "bag,urban,commute"
  },
  {
    sku: "AC-BB-HR",
    name: "BeatBand HR",
    category: "Accessoires",
    price_cents: 12_900,
    stock_quantity: 12,
    week_revenue_cents: 56_000,
    week_units: 20,
    conversion_rate: 0.036,
    style_tags: "wearable,hr,training"
  }
]

created = products.map { |attrs| CatalogProduct.create!(attrs) }
by_sku = created.index_by(&:sku)

o1 = DemoOrder.create!(
  order_number: "ORD-2024-1042",
  carrier: "Colissimo",
  tracking_number: "FR883920184",
  status: "expedie",
  eta: Date.new(2025, 3, 28),
  destination_city: "Lyon"
)
DemoOrderItem.create!(demo_order: o1, catalog_product: by_sku["CH-LM-EN"], quantity: 1)
DemoOrderItem.create!(demo_order: o1, catalog_product: by_sku["TH-PK-HD"], quantity: 1)

o2 = DemoOrder.create!(
  order_number: "ORD-2024-2201",
  carrier: "Chronopost",
  tracking_number: "CH772910022",
  status: "en_route",
  eta: Date.new(2025, 3, 26),
  destination_city: "Paris"
)
DemoOrderItem.create!(demo_order: o2, catalog_product: by_sku["AC-CP-20"], quantity: 2)

o3 = DemoOrder.create!(
  order_number: "ORD-2025-0108",
  carrier: "DPD",
  tracking_number: "DPD4492100",
  status: "prepare",
  eta: Date.new(2025, 3, 30),
  destination_city: "Bordeaux"
)
DemoOrderItem.create!(demo_order: o3, catalog_product: by_sku["TB-FR-WN"], quantity: 1)
