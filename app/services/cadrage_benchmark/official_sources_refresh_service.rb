# frozen_string_literal: true

require "yaml"

module CadrageBenchmark
  # Refreshes the RAG corpus from official vendor documentation.
  #
  # The ingestion service deduplicates by content hash and, with
  # replace_source_url, replaces the previous version of a URL when vendors
  # update their docs.
  class OfficialSourcesRefreshService
    DEFAULT_CONFIG_PATH = Rails.root.join("config/benchmark_official_sources.yml")

    Result = Struct.new(:source, :status, :document_id, :error, keyword_init: true)

    class << self
      def call(config_path: DEFAULT_CONFIG_PATH, force: false)
        new(config_path: config_path, force: force).call
      end
    end

    def initialize(config_path:, force: false)
      @config_path = Pathname.new(config_path)
      @force = ActiveModel::Type::Boolean.new.cast(force)
    end

    def call
      source_rows.map { |attrs| refresh_one(attrs) }
    end

    private

    attr_reader :config_path, :force

    def source_rows
      config = YAML.safe_load_file(config_path, aliases: true) || {}
      Array(config.fetch("sources"))
    rescue KeyError
      raise ArgumentError, "Clé sources manquante dans #{config_path}"
    end

    def refresh_one(attrs)
      attrs = attrs.with_indifferent_access
      doc = IngestionService.call(
        source: attrs.fetch(:source),
        title: attrs[:title],
        source_type: attrs[:source_type].presence || "vendor_doc",
        solution_name: attrs[:solution_name],
        force: force,
        replace_source_url: true
      )

      Result.new(
        source: attrs[:source],
        status: doc ? "indexed" : "unchanged",
        document_id: doc&.id
      )
    rescue StandardError => e
      Rails.logger.error("[CadrageBenchmark::OfficialSourcesRefreshService] #{attrs[:source]} — #{e.class}: #{e.message}")
      Result.new(source: attrs[:source], status: "failed", error: "#{e.class}: #{e.message}")
    end
  end
end
