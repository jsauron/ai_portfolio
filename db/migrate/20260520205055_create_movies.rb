# frozen_string_literal: true

class CreateMovies < ActiveRecord::Migration[8.1]
  def change
    create_table :movies do |t|
      t.string :title, null: false
      t.integer :release_year, null: false
      t.integer :tmdb_id, null: false
      t.float :latitude, null: false
      t.float :longitude, null: false
      t.string :poster_path
      t.string :netflix_type
      t.string :netflix_url
      t.decimal :netflix_price, precision: 6, scale: 2
      t.string :prime_video_type
      t.string :prime_video_url
      t.decimal :prime_video_price, precision: 6, scale: 2
      t.string :disney_plus_type
      t.string :disney_plus_url
      t.decimal :disney_plus_price, precision: 6, scale: 2
      t.string :apple_tv_plus_type
      t.string :apple_tv_plus_url
      t.decimal :apple_tv_plus_price, precision: 6, scale: 2
      t.string :hbo_max_type
      t.string :hbo_max_url
      t.decimal :hbo_max_price, precision: 6, scale: 2

      t.timestamps
    end

    add_index :movies, :tmdb_id, unique: true
    add_index :movies, :release_year
  end
end
