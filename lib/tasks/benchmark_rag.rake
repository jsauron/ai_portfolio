# frozen_string_literal: true

namespace :benchmark do
  desc "Indexe un fichier ou une URL (TITLE= SOURCE_TYPE= SOLUTION_NAME= FORCE=1 optionnels)"
  task :ingest, [ :source ] => :environment do |_t, args|
    source = args[:source].presence || ENV["SOURCE"].presence
    abort "Usage : bin/rails benchmark:ingest[path] ou SOURCE=https://..." if source.blank?

    doc = CadrageBenchmark::IngestionService.call(
      source: source,
      title: ENV["TITLE"].presence,
      source_type: ENV["SOURCE_TYPE"].presence,
      solution_name: ENV["SOLUTION_NAME"].presence,
      force: ENV["FORCE"].present?
    )
    puts(doc ? "OK — document ##{doc.id} indexé." : "Skip — déjà indexé (FORCE=1 pour ré-ingérer).")
  end

  desc "Indexe récursivement .md, .txt, .pdf (DIR= chemin racine)"
  task :ingest_dir, [ :path ] => :environment do |_t, args|
    root = args[:path].presence || ENV["DIR"].presence || Rails.root.join("db/rag_seeds").to_s
    root_path = Pathname.new(root)
    abort "Répertoire introuvable : #{root}" unless root_path.directory?

    pattern = root_path.join("**", "*.{md,txt,pdf}").to_s
    files = Dir.glob(pattern, File::FNM_CASEFOLD).sort
    abort "Aucun fichier .md/.txt/.pdf sous #{root}" if files.empty?

    files.each do |path|
      puts "→ #{path}"
      CadrageBenchmark::IngestionService.call(source: path, force: ENV["FORCE"].present?)
    end
    puts "OK — #{files.size} fichier(s) traité(s)."
  end

  desc "Statistiques du corpus RAG (documents, chunks, tokens, taille embeddings estimée)"
  task stats: :environment do
    unless ActiveRecord::Base.connection.data_source_exists?("benchmark_documents")
      abort "Tables benchmark_* absentes — exécutez les migrations."
    end

    docs = BenchmarkDocument.count
    chunks = BenchmarkChunk.count
    solutions = BenchmarkSolution.count
    tokens = BenchmarkChunk.where.not(token_count: nil).sum(:token_count)
    dims = 1536
    bytes_per_float = 4
    est_mb = (chunks * dims * bytes_per_float) / 1_048_576.0

    puts <<~STATS
      Documents : #{docs}
      Chunks    : #{chunks}
      Solutions : #{solutions}
      Tokens (somme token_count) : #{tokens}
      Embeddings (~#{dims}d float32) : ~#{format('%.2f', est_mb)} Mo
    STATS
  end

  desc "Recalcule les embeddings (chunks sans vecteur ; FORCE=1 pour tout)"
  task reindex: :environment do
    rel =
      if ENV["FORCE"].present?
        BenchmarkChunk.all
      else
        BenchmarkChunk.where("embedding IS NULL")
      end

    count = rel.count
    abort "Aucun chunk à traiter." if count.zero?

    puts "#{count} chunk(s) à ré-embedder…"
    rel.find_each.with_index do |chunk, i|
      vec = GithubModelsClient.embed(input: chunk.content)
      chunk.update!(embedding: vec)
      puts "  [#{i + 1}/#{count}] chunk ##{chunk.id}" if ((i + 1) % 20).zero?
    end
    puts "OK."
  end

  desc "Recherche sémantique rapide (QUERY= ou argument)"
  task :search, [ :query ] => :environment do |_t, args|
    q = args[:query].presence || ENV["QUERY"].presence
    abort "Usage : bin/rails benchmark:search['votre requête'] ou QUERY=..." if q.blank?

    vec = GithubModelsClient.embed(input: q)
    results = BenchmarkChunk.includes(:benchmark_document).nearest_neighbors(:embedding, vec, distance: "cosine").limit(5)

    results.each_with_index do |chunk, idx|
      doc = chunk.benchmark_document
      dist = chunk.try(:neighbor_distance)
      excerpt = chunk.content.to_s.truncate(280)
      puts <<~ROW

        --- #{idx + 1} — distance=#{dist.inspect} —
        Document : #{doc&.title} (#{doc&.source_type})
        Extrait : #{excerpt}
      ROW
    end
  end

  desc "Indexe les fichiers db/rag_seeds/*.md (frontmatter YAML requis dans chaque fichier)"
  task seed: :environment do
    dir = Rails.root.join("db/rag_seeds")
    abort "Dossier manquant : #{dir}" unless dir.directory?

    files = Dir.glob(dir.join("*.md")).sort
    abort "Aucun .md dans #{dir}" if files.empty?

    files.each do |path|
      puts "→ #{File.basename(path)}"
      CadrageBenchmark::IngestionService.call(source: path.to_s, force: ENV["FORCE"].present?)
    end
    puts "OK — #{files.size} fichier(s)."
  end

  desc "Actualise le corpus RAG depuis les documentations officielles (FORCE=1 optionnel)"
  task refresh_official_sources: :environment do
    results = CadrageBenchmark::OfficialSourcesRefreshService.call(force: ENV["FORCE"].present?)
    grouped = results.group_by(&:status)

    results.each do |result|
      label =
        if result.document_id
          "doc ##{result.document_id}"
        elsif result.error
          result.error
        else
          "contenu inchangé"
        end
      puts "#{result.status.upcase} — #{result.source} — #{label}"
    end

    puts "Résumé — " + grouped.transform_values(&:size).sort.to_h.map { |k, v| "#{k}: #{v}" }.join(", ")

    failed = grouped.fetch("failed", [])
    abort "#{failed.size} source(s) en échec." if failed.any? && ENV["STRICT"].present?
  end
end
