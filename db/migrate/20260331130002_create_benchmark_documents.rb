# frozen_string_literal: true

class CreateBenchmarkDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :benchmark_documents do |t|
      t.string :title, null: false
      t.string :source_type, null: false
      t.string :source_url
      t.string :content_hash, null: false
      t.references :benchmark_solution, foreign_key: true, null: true
      t.jsonb :metadata, default: {}, null: false
      t.datetime :indexed_at
      t.timestamps
    end

    add_index :benchmark_documents, :source_type
    add_index :benchmark_documents, :content_hash, unique: true
  end
end
