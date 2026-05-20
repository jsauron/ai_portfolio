# frozen_string_literal: true

module Cinemap
  class ImportYearJob < ApplicationJob
    queue_as :default

    retry_on StandardError, wait: :polynomially_longer, attempts: 2

    def perform(year, force = false)
      ImportYearService.import!(year.to_i, force: force)
    end
  end
end
