# frozen_string_literal: true

require "tiktoken_ruby"

module CadrageBenchmark
  # Découpe un texte en chunks token-aware (cl100k_base) + enrichissement metadata RAG.
  class ChunkingService
    MAX_CHUNK_TOKENS = 512
    MERGE_UNDER_TOKENS = 100
    OVERLAP_TOKENS = 60
    TINY_DOC_TOKENS = 50

    SENTENCE_SPLIT = /(?<=[.!?…])\s+/.freeze

    CRITERIA_KEYWORDS = {
      "b2b_native" => %w[
        b2b multi-account quote rfq pricing tiers corporate rôles acheteur acheteur
        compte négocié tarif entreprise workflow devis réquisition
      ],
      "pim_ecosystem" => %w[
        pim akeneo catalogue attributs produit dam enrichissement pimcore inriver
        master data fiche produit médias
      ],
      "erp_integration" => %w[
        erp sap sage api middleware edi connecteur sync synchronisation intégration
        dynamics oracle webhooks
      ],
      "time_to_market" => %w[
        déploiement saas no-code time-to-market agilité rapidité time to market
        mise en ligne sprint itération
      ],
      "tco" => %w[
        coût licence tco pricing abonnement infrastructure hébergement budget license
        opex capex tarification
      ]
    }.freeze

    POSITIVE_WORDS = %w[
      excellent robuste mature flexible recommandé solide performant efficace
      pertinent avantage idéal simplifie gain réussite stable
    ].freeze

    NEGATIVE_WORDS = %w[
      limite fragile complexe coûteux risque difficile manque restriction lourd
      décevant bug instable contraignant
    ].freeze

    COMMERCE_PLATFORM = /\b([A-Za-z][A-Za-z0-9\-]{1,40})\s+(Commerce|Platform)\b/i.freeze

    class << self
      def call(text, metadata: {})
        new(text, metadata).call
      end
    end

    def initialize(text, base_metadata)
      @raw = text.to_s
      @base = base_metadata.is_a?(Hash) ? base_metadata.stringify_keys : {}
    end

    def call
      body = utf8_text(@raw)
      return [] if body.strip.empty?

      tokens = encoder.encode_ordinary(body)
      return [ single_chunk_hash(body, tokens.size) ] if tokens.size < TINY_DOC_TOKENS

      sections = split_by_markdown_headers(body)
      raw_chunks = sections.flat_map { |section| split_section_to_chunks(section) }
      merged = merge_small_consecutive(raw_chunks)
      overlapped = apply_token_overlap(merged)
      overlapped.map.with_index { |content, i| build_chunk_hash(content, i) }
    end

    private

    def encoder
      @encoder ||= Tiktoken.get_encoding("cl100k_base")
    end

    def utf8_text(str)
      str.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    end

    def token_count(text)
      encoder.encode_ordinary(text).length
    end

    def single_chunk_hash(content, count)
      build_chunk_hash(content, 0, override_tokens: count)
    end

    def build_chunk_hash(content, chunk_index, override_tokens: nil)
      count = override_tokens || token_count(content)
      chunk_meta = chunk_metadata_for(content)
      meta = merge_chunk_metadata(chunk_meta)
      {
        content: content,
        chunk_index: chunk_index,
        token_count: count,
        metadata: meta
      }
    end

    def merge_chunk_metadata(chunk_meta)
      meta = @base.stringify_keys.dup
      chunk_meta.each do |key, value|
        if key == "solution_slugs" || key == "criteria_tags"
          meta[key] = (Array(meta[key]) + Array(value)).uniq
        else
          meta[key] = value
        end
      end
      meta
    end

    def split_by_markdown_headers(text)
      parts = text.split(/(?=\n(?:###\s|##\s))/m)
      parts.map(&:strip).reject(&:empty?)
    end

    def split_section_to_chunks(section)
      return [ section ] if token_count(section) <= MAX_CHUNK_TOKENS

      paras = section.split(/\n{2,}/).map(&:strip).reject(&:empty?)
      paras.flat_map { |p| split_paragraph_if_needed(p) }
    end

    def split_paragraph_if_needed(paragraph)
      return [ paragraph ] if token_count(paragraph) <= MAX_CHUNK_TOKENS

      sentences = paragraph.split(SENTENCE_SPLIT).map(&:strip).reject(&:empty?)
      return split_hard(paragraph) if sentences.size <= 1

      sentences.flat_map { |s| split_sentence_or_hard(s) }
    end

    def split_sentence_or_hard(sentence)
      return [ sentence ] if token_count(sentence) <= MAX_CHUNK_TOKENS

      split_hard(sentence)
    end

    def split_hard(text)
      ids = encoder.encode_ordinary(text)
      return [ text ] if ids.empty?

      ids.each_slice(MAX_CHUNK_TOKENS).map { |slice| encoder.decode(slice) }
    end

    def merge_small_consecutive(chunks)
      return [] if chunks.empty?

      out = []
      buf = chunks.first
      chunks.drop(1).each do |piece|
        if token_count(buf) < MERGE_UNDER_TOKENS && token_count(piece) < MERGE_UNDER_TOKENS
          joined = "#{buf}\n\n#{piece}"
          if token_count(joined) <= MAX_CHUNK_TOKENS
            buf = joined
            next
          end
        end
        out << buf
        buf = piece
      end
      out << buf
      out
    end

    def apply_token_overlap(chunks)
      return chunks if chunks.size <= 1

      result = [ chunks.first ]
      (1...chunks.size).each do |i|
        prev_ids = encoder.encode_ordinary(chunks[i - 1])
        overlap_ids = prev_ids.last(OVERLAP_TOKENS)
        prefix = overlap_ids.empty? ? "" : encoder.decode(overlap_ids)
        combined = [ prefix, chunks[i] ].reject(&:blank?).join("\n\n").strip
        result << combined
      end
      result
    end

    def chunk_metadata_for(content)
      down = content.downcase
      {
        "solution_slugs" => detect_solution_slugs(content, down),
        "criteria_tags" => detect_criteria_tags(down),
        "sentiment" => simple_sentiment(down)
      }
    end

    def detect_solution_slugs(text, down)
      slugs = []
      known_rows.each do |slug, phrases|
        phrases.each do |phrase|
          next if phrase.blank?

          slugs << slug if down.include?(phrase.downcase)
        end
      end
      text.scan(COMMERCE_PLATFORM) do |base, _kind|
        slug = match_solution_prefix(base)
        slugs << slug if slug
      end
      slugs.uniq
    end

    def known_rows
      @known_rows ||= BenchmarkSolution.pluck(:name, :slug, :aliases).each_with_object({}) do |(name, slug, aliases), h|
        h[slug] ||= []
        h[slug] << name.to_s
        h[slug] << slug.to_s
        Array(aliases).each { |a| h[slug] << a.to_s }
        h[slug].uniq!
      end
    end

    def match_solution_prefix(word)
      w = word.to_s.strip
      return nil if w.blank?

      BenchmarkSolution.where(
        "name ILIKE ? OR EXISTS (SELECT 1 FROM unnest(aliases) AS a WHERE a::text ILIKE ?)",
        "#{w}%",
        "#{w}%"
      ).pick(:slug)
    end

    def detect_criteria_tags(down)
      CRITERIA_KEYWORDS.each_with_object([]) do |(key, words), tags|
        tags << key if words.any? { |w| down.include?(w.downcase) }
      end.uniq
    end

    def simple_sentiment(down)
      pos = POSITIVE_WORDS.count { |w| down.include?(w.downcase) }
      neg = NEGATIVE_WORDS.count { |w| down.include?(w.downcase) }
      return "neutral" if pos == neg

      pos > neg ? "positive" : "negative"
    end
  end
end
