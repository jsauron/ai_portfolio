# frozen_string_literal: true

class CreateDvfTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :dvf_transactions do |t|
      t.string :id_mutation, null: false
      t.string :insee_code, null: false
      t.string :commune_name
      t.string :department_code
      t.date :date_mutation
      t.decimal :valeur_fonciere, precision: 14, scale: 2
      t.string :nature_mutation
      t.string :type_local
      t.decimal :surface_reelle_bati, precision: 8, scale: 2
      t.integer :nombre_pieces_principales
      t.decimal :surface_terrain, precision: 10, scale: 2
      t.decimal :prix_m2, precision: 10, scale: 2
      t.float :latitude
      t.float :longitude
      t.integer :annee_source
      t.string :source, null: false, default: "datagouv_dvf"
      t.datetime :fetched_at
      t.timestamps
    end

    add_index :dvf_transactions, :insee_code
    add_index :dvf_transactions, :date_mutation
    add_index :dvf_transactions, %i[insee_code type_local]
    add_index :dvf_transactions, %i[insee_code date_mutation]
    add_index :dvf_transactions, %i[id_mutation annee_source], unique: true

    add_column :communes, :dvf_last_fetched_at, :datetime
    add_column :communes, :dvf_source, :string, default: "csv_insee", null: false
  end
end
