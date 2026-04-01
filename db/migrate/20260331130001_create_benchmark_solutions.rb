# frozen_string_literal: true

class CreateBenchmarkSolutions < ActiveRecord::Migration[8.1]
  def change
    create_table :benchmark_solutions do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :aliases, array: true, default: []
      t.string :vendor
      t.string :category, default: "b2b", null: false
      t.jsonb :metadata, default: {}, null: false
      t.timestamps
    end

    add_index :benchmark_solutions, :slug, unique: true
    add_index :benchmark_solutions, :aliases, using: :gin
  end
end
