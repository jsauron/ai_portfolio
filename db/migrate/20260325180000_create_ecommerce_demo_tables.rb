class CreateEcommerceDemoTables < ActiveRecord::Migration[8.1]
  def change
    unless table_exists?(:catalog_products)
      create_table :catalog_products do |t|
        t.string :sku, null: false
        t.string :name, null: false
        t.string :category, null: false
        t.integer :price_cents, null: false, default: 0
        t.integer :stock_quantity, null: false, default: 0
        t.string :stock_status, null: false, default: "in_stock"
        t.integer :weekly_revenue_cents, default: 0
        t.integer :units_sold_week, default: 0
        t.decimal :conversion_rate, precision: 5, scale: 4, default: 0
        t.text :style_tags

        t.timestamps
      end
      add_index :catalog_products, :sku, unique: true
    end

    unless table_exists?(:demo_orders)
      create_table :demo_orders do |t|
        t.string :order_number, null: false
        t.string :carrier
        t.string :tracking_number
        t.string :status, null: false, default: "expedie"
        t.string :eta
        t.string :city

        t.timestamps
      end
      add_index :demo_orders, :order_number, unique: true
    end

    unless table_exists?(:demo_order_items)
      create_table :demo_order_items do |t|
        t.references :demo_order, null: false, foreign_key: true
        t.references :catalog_product, null: false, foreign_key: true
        t.integer :quantity, null: false, default: 1

        t.timestamps
      end
      add_index :demo_order_items, [ :demo_order_id, :catalog_product_id ], unique: true, name: "idx_order_product_unique"
    end
  end
end
