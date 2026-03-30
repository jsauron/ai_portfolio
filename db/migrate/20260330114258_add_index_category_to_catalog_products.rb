class AddIndexCategoryToCatalogProducts < ActiveRecord::Migration[8.1]
  def change
    add_index :catalog_products, :category
  end
end
