# frozen_string_literal: true

module CatalogProducts
  class StockOutagesQuery < BaseQuery
    def initialize(scope: CatalogProduct.all)
      @scope = scope
    end

    def call
      {
        ruptures: scope.ruptured.order(:category, :name),
        low_stock: scope.low_stock.order(:category, :name)
      }
    end

    private

    attr_reader :scope
  end
end
