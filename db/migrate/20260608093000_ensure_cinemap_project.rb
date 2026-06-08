# frozen_string_literal: true

class EnsureCinemapProject < ActiveRecord::Migration[8.1]
  TITLE = "CinéMap"
  DESCRIPTION = "Cartographie interactive des sorties cinéma par année, avec disponibilité streaming en France."
  CONTENT = "Import TMDB par année de sortie, géolocalisation par pays de production sur un globe Mapbox, clusters et popups avec affiches et liens Netflix, Prime Video, Disney+, Apple TV+ et HBO Max."

  def up
    return unless table_exists?(:projects)

    now = quote(Time.current)
    execute <<~SQL.squish
      INSERT INTO projects (title, description, content, created_at, updated_at)
      SELECT #{quote(TITLE)}, #{quote(DESCRIPTION)}, #{quote(CONTENT)}, #{now}, #{now}
      WHERE NOT EXISTS (
        SELECT 1 FROM projects WHERE title = #{quote(TITLE)}
      )
    SQL
  end

  def down
    return unless table_exists?(:projects)

    execute <<~SQL.squish
      DELETE FROM projects
      WHERE title = #{quote(TITLE)}
        AND description = #{quote(DESCRIPTION)}
        AND content = #{quote(CONTENT)}
    SQL
  end
end
