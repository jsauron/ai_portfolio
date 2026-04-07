# frozen_string_literal: true

class UrbanAssistCoreTables < ActiveRecord::Migration[8.1]
  def change
    enable_extension "unaccent" unless extension_enabled?("unaccent")

    create_table :users do |t|
      t.string :email, null: false, default: ""
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.datetime :remember_created_at
      t.boolean :buyer, default: false
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :reset_password_token, unique: true

    create_table :communes do |t|
      t.string :insee_code
      t.string :name
      t.string :department
      t.string :region
      t.decimal :avg_price_sqm
      t.decimal :median_price_sqm
      t.integer :total_transactions
      t.integer :transactions_last_year
      t.decimal :price_evolution_1y
      t.decimal :price_evolution_3y
      t.date :last_updated
      t.float :avg_rent_sqm
      t.float :rent_quality
      t.float :nb_obs_commune
      t.integer :population
      t.float :superficie_km2
      t.integer :densite
      t.integer :altitude_moyenne
      t.integer :altitude_minimale
      t.integer :altitude_maximale
      t.float :latitude_mairie
      t.float :longitude_mairie
      t.float :latitude_centre
      t.float :longitude_centre
      t.integer :niveau_equipements_services
      t.string :url_wikipedia
      t.string :url_villedereve
      t.timestamps
    end

    create_table :chats do |t|
      t.string :title
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end

    create_table :messages do |t|
      t.text :content
      t.string :role
      t.references :chat, null: false, foreign_key: true
      t.timestamps
    end

    create_table :favorites do |t|
      t.text :note
      t.references :chat, null: false, foreign_key: true
      t.references :commune, null: false, foreign_key: true
      t.timestamps
    end
  end
end
