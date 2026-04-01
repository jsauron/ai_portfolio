# frozen_string_literal: true

class CreateBenchmarkChunks < ActiveRecord::Migration[8.1]
  def change
    create_table :benchmark_chunks do |t|
      t.references :benchmark_document, null: false, foreign_key: true
      t.text :content, null: false
      t.integer :chunk_index, null: false, default: 0
      t.integer :token_count
      t.vector :embedding, limit: 1536
      t.jsonb :metadata, default: {}, null: false
      t.timestamps
    end

    add_index :benchmark_chunks, %i[benchmark_document_id chunk_index]

    add_index :benchmark_chunks, :embedding,
              using: :hnsw,
              opclass: :vector_cosine_ops,
              name: "index_benchmark_chunks_on_embedding_hnsw"
  end
end
