# frozen_string_literal: true

# Référentiel solutions benchmark B2B (RAG / cadrage).
# Nécessite la migration pgvector + tables benchmark_*.

rows = [
  {
    name: "OroCommerce",
    slug: "orocommerce",
    aliases: [ "Oro Commerce", "Oro B2B", "OroCRM Commerce" ],
    vendor: "Oro Inc.",
    category: "b2b",
    metadata: {}
  },
  {
    name: "BigCommerce B2B",
    slug: "bigcommerce-b2b",
    aliases: [ "BigCommerce B2B Edition", "BigCommerce Enterprise" ],
    vendor: "BigCommerce",
    category: "b2b",
    metadata: {}
  },
  {
    name: "Shopify Plus",
    slug: "shopify-plus",
    aliases: [ "Shopify Plus B2B", "Shopify B2B" ],
    vendor: "Shopify",
    category: "b2b",
    metadata: {}
  },
  {
    name: "Adobe Commerce",
    slug: "adobe-commerce",
    aliases: [ "Magento 2", "Magento Commerce", "Adobe Commerce Cloud" ],
    vendor: "Adobe",
    category: "b2b",
    metadata: {}
  }
]

rows.each do |attrs|
  BenchmarkSolution.find_or_initialize_by(slug: attrs[:slug]).tap do |s|
    s.assign_attributes(attrs)
    s.save!
  end
end
