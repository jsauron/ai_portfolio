# frozen_string_literal: true

# Requiert pgvector installé côté PostgreSQL (ex. macOS : brew install pgvector, puis restart du serveur PG).
class EnableVectorExtension < ActiveRecord::Migration[8.1]
  def change
    enable_extension "vector"
  end
end
