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

ActiveRecord::Schema[8.1].define(version: 2026_03_30_114258) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "projects", force: :cascade do |t|
    t.text "content"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "title"
    t.datetime "updated_at", null: false
  end

  add_foreign_key "demo_order_items", "catalog_products"
  add_foreign_key "demo_order_items", "demo_orders"
end
