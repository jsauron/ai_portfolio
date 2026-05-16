# frozen_string_literal: true

module CatalogProducts
  class OrderedQuery < BaseQuery
    def initialize(scope: CatalogProduct.all, limit: nil)
      @scope = scope
      @limit = limit
    end

    def call
      ordered = scope.order(:category, :name)
      return ordered unless limit.present?

      ordered.limit(limit)
    end

    private

    attr_reader :scope, :limit
  end
end
