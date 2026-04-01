# frozen_string_literal: true

class BenchmarkDocument < ApplicationRecord
  SOURCE_TYPES = %w[vendor_doc integrator_feedback analyst_report internal_note].freeze

  belongs_to :benchmark_solution, optional: true, inverse_of: :benchmark_documents
  has_many :benchmark_chunks, dependent: :destroy, inverse_of: :benchmark_document

  validates :title, :source_type, :content_hash, presence: true
  validates :content_hash, uniqueness: true
  validates :source_type, inclusion: { in: SOURCE_TYPES }

  scope :by_source_type, ->(type) { where(source_type: type) }
  scope :by_solution, ->(solution) { where(benchmark_solution: solution) }
end
