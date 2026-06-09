# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_06_08_093000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "unaccent"
  enable_extension "vector"

  create_table "benchmark_chunks", force: :cascade do |t|
    t.bigint "benchmark_document_id", null: false
    t.integer "chunk_index", default: 0, null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.vector "embedding", limit: 1536
    t.jsonb "metadata", default: {}, null: false
    t.integer "token_count"
    t.datetime "updated_at", null: false
    t.index ["benchmark_document_id", "chunk_index"], name: "idx_on_benchmark_document_id_chunk_index_046b19b190"
    t.index ["benchmark_document_id"], name: "index_benchmark_chunks_on_benchmark_document_id"
    t.index ["embedding"], name: "index_benchmark_chunks_on_embedding_hnsw", opclass: :vector_cosine_ops, using: :hnsw
  end

  create_table "benchmark_documents", force: :cascade do |t|
    t.bigint "benchmark_solution_id"
    t.string "content_hash", null: false
    t.datetime "created_at", null: false
    t.datetime "indexed_at"
    t.jsonb "metadata", default: {}, null: false
    t.string "source_type", null: false
    t.string "source_url"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["benchmark_solution_id"], name: "index_benchmark_documents_on_benchmark_solution_id"
    t.index ["content_hash"], name: "index_benchmark_documents_on_content_hash", unique: true
    t.index ["source_type"], name: "index_benchmark_documents_on_source_type"
  end

  create_table "benchmark_solutions", force: :cascade do |t|
    t.string "aliases", default: [], array: true
    t.string "category", default: "b2b", null: false
    t.datetime "created_at", null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.string "vendor"
    t.index ["aliases"], name: "index_benchmark_solutions_on_aliases", using: :gin
    t.index ["slug"], name: "index_benchmark_solutions_on_slug", unique: true
  end

  create_table "catalog_products", force: :cascade do |t|
    t.string "category"
    t.decimal "conversion_rate", precision: 6, scale: 4, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name"
    t.integer "price_cents", default: 0, null: false
    t.string "sku"
    t.integer "stock_quantity", default: 0, null: false
    t.integer "stock_status", default: 0, null: false
    t.text "style_tags"
    t.datetime "updated_at", null: false
    t.integer "week_revenue_cents", default: 0, null: false
    t.integer "week_units", default: 0, null: false
    t.index ["category"], name: "index_catalog_products_on_category"
    t.index ["sku"], name: "index_catalog_products_on_sku", unique: true
  end

  create_table "chats", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.string "visitor_token", null: false
    t.index ["visitor_token"], name: "index_chats_on_visitor_token"
  end

  create_table "communes", force: :cascade do |t|
    t.integer "altitude_maximale"
    t.integer "altitude_minimale"
    t.integer "altitude_moyenne"
    t.decimal "avg_price_sqm"
    t.float "avg_rent_sqm"
    t.datetime "created_at", null: false
    t.integer "densite"
    t.string "department"
    t.datetime "dvf_last_fetched_at"
    t.string "dvf_source", default: "csv_insee", null: false
    t.string "insee_code"
    t.date "last_updated"
    t.float "latitude_centre"
    t.float "latitude_mairie"
    t.float "longitude_centre"
    t.float "longitude_mairie"
    t.decimal "median_price_sqm"
    t.string "name"
    t.float "nb_obs_commune"
    t.integer "niveau_equipements_services"
    t.integer "population"
    t.decimal "price_evolution_1y"
    t.decimal "price_evolution_3y"
    t.string "region"
    t.float "rent_quality"
    t.float "superficie_km2"
    t.integer "total_transactions"
    t.integer "transactions_last_year"
    t.datetime "updated_at", null: false
    t.string "url_villedereve"
    t.string "url_wikipedia"
    t.index ["department"], name: "index_communes_on_department"
    t.index ["insee_code"], name: "index_communes_on_insee_code"
    t.index ["region"], name: "index_communes_on_region"
    t.index ["transactions_last_year", "price_evolution_1y"], name: "index_communes_on_transactions_and_evolution"
  end

  create_table "demo_order_items", force: :cascade do |t|
    t.bigint "catalog_product_id", null: false
    t.datetime "created_at", null: false
    t.bigint "demo_order_id", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_product_id"], name: "index_demo_order_items_on_catalog_product_id"
    t.index ["demo_order_id", "catalog_product_id"], name: "index_demo_order_items_unique", unique: true
    t.index ["demo_order_id"], name: "index_demo_order_items_on_demo_order_id"
  end

  create_table "demo_orders", force: :cascade do |t|
    t.string "carrier"
    t.datetime "created_at", null: false
    t.string "destination_city"
    t.date "eta"
    t.string "order_number"
    t.string "status"
    t.string "tracking_number"
    t.datetime "updated_at", null: false
    t.index ["order_number"], name: "index_demo_orders_on_order_number", unique: true
  end

  create_table "dvf_transactions", force: :cascade do |t|
    t.integer "annee_source"
    t.string "commune_name"
    t.datetime "created_at", null: false
    t.date "date_mutation"
    t.string "department_code"
    t.datetime "fetched_at"
    t.string "id_mutation", null: false
    t.string "insee_code", null: false
    t.float "latitude"
    t.float "longitude"
    t.string "nature_mutation"
    t.integer "nombre_pieces_principales"
    t.decimal "prix_m2", precision: 10, scale: 2
    t.string "source", default: "datagouv_dvf", null: false
    t.decimal "surface_reelle_bati", precision: 8, scale: 2
    t.decimal "surface_terrain", precision: 10, scale: 2
    t.string "type_local"
    t.datetime "updated_at", null: false
    t.decimal "valeur_fonciere", precision: 14, scale: 2
    t.index ["date_mutation"], name: "index_dvf_transactions_on_date_mutation"
    t.index ["id_mutation", "annee_source"], name: "index_dvf_transactions_on_id_mutation_and_annee_source", unique: true
    t.index ["insee_code", "date_mutation"], name: "index_dvf_transactions_on_insee_code_and_date_mutation"
    t.index ["insee_code", "type_local"], name: "index_dvf_transactions_on_insee_code_and_type_local"
    t.index ["insee_code"], name: "index_dvf_transactions_on_insee_code"
  end

  create_table "favorites", force: :cascade do |t|
    t.bigint "chat_id", null: false
    t.bigint "commune_id", null: false
    t.datetime "created_at", null: false
    t.text "note"
    t.datetime "updated_at", null: false
    t.index ["chat_id"], name: "index_favorites_on_chat_id"
    t.index ["commune_id"], name: "index_favorites_on_commune_id"
  end

  create_table "messages", force: :cascade do |t|
    t.bigint "chat_id", null: false
    t.text "content"
    t.datetime "created_at", null: false
    t.string "role"
    t.datetime "updated_at", null: false
    t.index ["chat_id"], name: "index_messages_on_chat_id"
  end

  create_table "movies", force: :cascade do |t|
    t.decimal "apple_tv_plus_price", precision: 6, scale: 2
    t.string "apple_tv_plus_type"
    t.string "apple_tv_plus_url"
    t.datetime "created_at", null: false
    t.decimal "disney_plus_price", precision: 6, scale: 2
    t.string "disney_plus_type"
    t.string "disney_plus_url"
    t.decimal "hbo_max_price", precision: 6, scale: 2
    t.string "hbo_max_type"
    t.string "hbo_max_url"
    t.float "latitude", null: false
    t.float "longitude", null: false
    t.decimal "netflix_price", precision: 6, scale: 2
    t.string "netflix_type"
    t.string "netflix_url"
    t.string "poster_path"
    t.decimal "prime_video_price", precision: 6, scale: 2
    t.string "prime_video_type"
    t.string "prime_video_url"
    t.integer "release_year", null: false
    t.string "title", null: false
    t.integer "tmdb_id", null: false
    t.datetime "updated_at", null: false
    t.index ["release_year"], name: "index_movies_on_release_year"
    t.index ["tmdb_id"], name: "index_movies_on_tmdb_id", unique: true
  end

  create_table "projects", force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "title"
    t.datetime "updated_at", null: false
  end

  add_foreign_key "benchmark_chunks", "benchmark_documents"
  add_foreign_key "benchmark_documents", "benchmark_solutions"
  add_foreign_key "demo_order_items", "catalog_products"
  add_foreign_key "demo_order_items", "demo_orders"
  add_foreign_key "favorites", "chats"
  add_foreign_key "favorites", "communes"
  add_foreign_key "messages", "chats"
end
