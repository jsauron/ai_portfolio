# frozen_string_literal: true

class AddCommunesPerformanceIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :communes, :insee_code, if_not_exists: true
    add_index :communes, :department, if_not_exists: true
    add_index :communes, :region, if_not_exists: true
    add_index :communes, %i[transactions_last_year price_evolution_1y],
              name: "index_communes_on_transactions_and_evolution",
              if_not_exists: true
  end
end
