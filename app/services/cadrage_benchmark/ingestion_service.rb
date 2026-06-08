# frozen_string_literal: true

require "digest"
require "net/http"
require "yaml"
require "nokogiri"

module CadrageBenchmark
  # Ingère un document (fichier ou URL) dans le corpus RAG benchmark.
  class IngestionService
    class << self
      def call(attrs)
        new(attrs).call
      end
    end

    def initialize(attrs)
      @attrs = attrs.with_indifferent_access
      @force = ActiveModel::Type::Boolean.new.cast(@attrs[:force])
    end

    def call
      raw = load_raw
      frontmatter, body = extract_frontmatter(raw)
      body_utf8 = utf8(body)
      hash = Digest::SHA256.hexdigest(body_utf8)
      source_url = http_url?(@attrs[:source].to_s.strip) ? @attrs[:source].to_s.strip : nil

      existing = BenchmarkDocument.find_by(content_hash: hash)
      if existing && !@force
        Rails.logger.info("[CadrageBenchmark::IngestionService] Skip (déjà indexé) content_hash=#{hash[0..15]}…")
        return nil
      end

      existing&.destroy! if existing && @force
      replace_stale_source_url_documents!(source_url, hash) if replace_source_url?

      title = resolve_title(frontmatter)
      source_type = resolve_source_type(frontmatter)
      validate_source_type!(source_type)

      solution = resolve_solution(frontmatter)
      doc = create_document!(title, source_type, hash, solution, frontmatter)

      base_meta = document_chunk_base_metadata(doc, frontmatter)
      chunk_payloads = ChunkingService.call(body_utf8, metadata: base_meta)
      return finalize_empty(doc) if chunk_payloads.empty?

      vectors = embed_chunks!(chunk_payloads)
      insert_chunks!(doc, chunk_payloads, vectors)
      tokens_total = chunk_payloads.sum { |c| c[:token_count].to_i }
      doc.update!(indexed_at: Time.current)

      Rails.logger.info(
        "[CadrageBenchmark::IngestionService] Ingested '#{title}': #{chunk_payloads.size} chunks, #{tokens_total} tokens"
      )
      doc
    end

    private

    def load_raw
      src = @attrs[:source].to_s.strip
      raise ArgumentError, "source requis" if src.blank?

      return fetch_url(src) if http_url?(src)
      return read_local_file(src) if File.file?(src)

      raise ArgumentError, "Source introuvable : #{src}"
    end

    def http_url?(src)
      uri = URI.parse(src)
      %w[http https].include?(uri.scheme)
    rescue URI::InvalidURIError
      false
    end

    def read_local_file(path)
      ext = File.extname(path).downcase
      return read_pdf(path) if ext == ".pdf"

      File.read(path, encoding: "UTF-8")
    end

    def read_pdf(path)
      require "pdf/reader"
      PDF::Reader.new(path).pages.map(&:text).join("\n\n")
    rescue LoadError
      raise "PDF non supporté (gem pdf-reader manquante)"
    end

    def fetch_url(url)
      uri = URI.parse(url)
      body = http_get_body(uri)
      html_to_text(body)
    end

    def http_get_body(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 45, open_timeout: 15) do |http|
        req = Net::HTTP::Get.new(uri)
        res = http.request(req)
        raise "HTTP #{res.code}" unless res.is_a?(Net::HTTPSuccess)

        res.body.to_s
      end
    end

    def html_to_text(html)
      doc = Nokogiri::HTML(html)
      doc.css("script, style, nav, footer, header").remove
      doc.at("body")&.text&.squish.presence || doc.text.squish
    end

    def extract_frontmatter(raw)
      s = raw.to_s.sub(/\A\uFEFF/, "")
      return [ {}, s ] unless s.strip.start_with?("---")

      m = s.match(/\A---\r?\n(.*?)\r?\n---\r?\n(.*)\z/m)
      return [ {}, s ] unless m

      fm = YAML.safe_load(m[1], permitted_classes: [ Symbol, Date, Time ], aliases: true) || {}
      [ fm.stringify_keys, m[2].to_s ]
    rescue Psych::SyntaxError => e
      Rails.logger.warn("[CadrageBenchmark::IngestionService] Frontmatter YAML invalide : #{e.message}")
      [ {}, s ]
    end

    def utf8(str)
      str.to_s.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    end

    def resolve_title(fm)
      @attrs[:title].presence || fm["title"].presence || default_title
    end

    def default_title
      src = @attrs[:source].to_s
      File.basename(src, File.extname(src)).tr("_-", " ").strip.titleize.presence || "Document benchmark"
    end

    def resolve_source_type(fm)
      @attrs[:source_type].presence || fm["source_type"].presence || "internal_note"
    end

    def validate_source_type!(type)
      return if BenchmarkDocument::SOURCE_TYPES.include?(type.to_s)

      raise ArgumentError, "source_type invalide : #{type.inspect}"
    end

    def normalize_solution_name(value)
      v = value.to_s.strip
      return nil if v.blank?
      return nil if v.casecmp("null").zero?

      v
    end

    def resolve_solution(frontmatter)
      name = normalize_solution_name(@attrs[:solution_name].presence || frontmatter["solution_name"])
      return nil if name.blank?

      BenchmarkSolution.find_or_create_by_name(name)
    end

    def create_document!(title, source_type, hash, solution, frontmatter)
      BenchmarkDocument.create!(
        title: title,
        source_type: source_type,
        source_url: http_url?(@attrs[:source].to_s.strip) ? @attrs[:source].to_s : nil,
        content_hash: hash,
        benchmark_solution: solution,
        metadata: frontmatter.except("title", "source_type", "solution_name").merge("ingested_via" => "CadrageBenchmark::IngestionService")
      )
    end

    def replace_source_url?
      ActiveModel::Type::Boolean.new.cast(@attrs[:replace_source_url])
    end

    def replace_stale_source_url_documents!(source_url, hash)
      return if source_url.blank?

      BenchmarkDocument.where(source_url: source_url)
        .where.not(content_hash: hash)
        .find_each(&:destroy!)
    end

    def document_chunk_base_metadata(doc, frontmatter)
      {
        "benchmark_document_id" => doc.id,
        "source_type" => doc.source_type,
        "document_title" => doc.title,
        "solution_slug" => doc.benchmark_solution&.slug,
        "frontmatter" => frontmatter.slice("title", "source_type", "solution_name")
      }.compact
    end

    def embed_chunks!(chunk_payloads)
      GithubModelsClient.embed_batch(inputs: chunk_payloads.map { |c| c[:content] })
    end

    def insert_chunks!(doc, chunk_payloads, vectors)
      raise ArgumentError, "Embeddings / chunks désynchronisés" if vectors.size != chunk_payloads.size

      now = Time.current
      rows = chunk_payloads.zip(vectors).map do |chunk, vec|
        {
          benchmark_document_id: doc.id,
          content: chunk[:content],
          chunk_index: chunk[:chunk_index],
          token_count: chunk[:token_count],
          metadata: chunk[:metadata],
          embedding: vec,
          created_at: now,
          updated_at: now
        }
      end

      BenchmarkChunk.insert_all!(rows)
    rescue ActiveRecord::NotNullViolation, ActiveRecord::StatementInvalid => e
      Rails.logger.warn("[CadrageBenchmark::IngestionService] insert_all! échoué (#{e.class}), fallback create! — #{e.message}")
      rows.each do |row|
        doc.benchmark_chunks.create!(
          content: row[:content],
          chunk_index: row[:chunk_index],
          token_count: row[:token_count],
          metadata: row[:metadata],
          embedding: row[:embedding]
        )
      end
    end

    def finalize_empty(doc)
      doc.update!(indexed_at: Time.current)
      Rails.logger.info("[CadrageBenchmark::IngestionService] Ingested '#{doc.title}': 0 chunks")
      doc
    end
  end
end
