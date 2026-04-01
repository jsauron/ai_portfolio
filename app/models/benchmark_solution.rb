# frozen_string_literal: true

class BenchmarkSolution < ApplicationRecord
  has_many :benchmark_documents, dependent: :destroy, inverse_of: :benchmark_solution

  validates :name, presence: true, uniqueness: true
  validates :slug, presence: true, uniqueness: true

  before_validation :assign_slug_from_name

  scope :by_category, ->(cat) { where(category: cat) }
  scope :search_by_alias, lambda { |term|
    q = term.to_s.strip
    next where("1=0") if q.blank?

    pattern = "%#{sanitize_sql_like(q)}%"
    where(
      "benchmark_solutions.name ILIKE :p OR EXISTS (SELECT 1 FROM unnest(benchmark_solutions.aliases) AS a WHERE a::text ILIKE :p)",
      p: pattern
    )
  }

  # Résout une référence issue des métadonnées RAG (slug canonique, variante ou alias).
  def self.resolve_rag_slug(ref)
    raw = ref.to_s.strip
    return nil if raw.blank?

    slug_param = raw.parameterize
    find_by(slug: raw) ||
      find_by(slug: slug_param) ||
      find_by("LOWER(name) = LOWER(?)", raw) ||
      where(
        "EXISTS (SELECT 1 FROM unnest(aliases) AS a WHERE LOWER(TRIM(a::text)) = LOWER(?))",
        raw
      ).limit(1).first
  end

  def self.find_or_create_by_name(name)
    trimmed = name.to_s.strip
    return nil if trimmed.blank?

    find_existing_for_label(trimmed) || create_after_lookup_failure(trimmed)
  end

  def self.find_existing_for_label(trimmed)
    slug = trimmed.parameterize
    find_by(slug: slug) ||
      find_by("LOWER(benchmark_solutions.name) = LOWER(?)", trimmed) ||
      find_by(
        "EXISTS (SELECT 1 FROM unnest(aliases) AS a WHERE LOWER(a::text) = LOWER(?))",
        trimmed
      )
  end

  def self.create_after_lookup_failure(trimmed)
    create!(name: trimmed, slug: trimmed.parameterize)
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    find_existing_for_label(trimmed)
  end
  private_class_method :find_existing_for_label, :create_after_lookup_failure

  private

  def assign_slug_from_name
    return if slug.present?
    return if name.blank?

    self.slug = name.parameterize
  end
end
