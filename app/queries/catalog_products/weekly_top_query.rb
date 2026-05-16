# frozen_string_literal: true

module CatalogProducts
  class WeeklyTopQuery < BaseQuery
    def initialize(scope: CatalogProduct.all, limit: 3)
      @scope = scope
      @limit = limit
    end

    def call
      scope.order(week_revenue_cents: :desc, week_units: :desc).limit(limit)
    end

    private

    attr_reader :scope, :limit
  end
end
