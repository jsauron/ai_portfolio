# frozen_string_literal: true

class ApplicationPresenter
  def initialize(record, view_context: nil)
    @record = record
    @view_context = view_context
  end

  private

  attr_reader :record, :view_context
end
