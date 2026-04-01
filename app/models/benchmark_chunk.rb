# frozen_string_literal: true

class BenchmarkChunk < ApplicationRecord
  belongs_to :benchmark_document, inverse_of: :benchmark_chunks

  has_neighbors :embedding

  validates :content, presence: true
  validates :chunk_index, presence: true

  scope :nearest_to, lambda { |vector, limit = 10|
    nearest_neighbors(:embedding, vector, distance: "cosine").limit(limit)
  }

  scope :by_solution_slug, lambda { |slug|
    s = slug.to_s
    where("metadata -> 'solution_slugs' @> ?::jsonb", [ s ].to_json)
  }

  scope :by_criteria, lambda { |tag|
    t = tag.to_s
    where("metadata -> 'criteria_tags' @> ?::jsonb", [ t ].to_json)
  }

  scope :above_threshold, lambda { |max_distance = 0.8|
    where("neighbor_distance <= ?", max_distance)
  }
end
