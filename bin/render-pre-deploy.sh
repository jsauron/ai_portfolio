#!/usr/bin/env bash
# Migrations base primaire (Urban Assist, DVF, etc.) avant chaque déploiement Render.
set -o errexit

bundle exec rails db:prepare

if [ -n "${TMDB_API_KEY:-}" ] && [ "${CINEMAP_SKIP_PREIMPORT:-}" != "true" ]; then
  echo "CinéMap: pre-import des années récentes (CINEMAP_IMPORT_YEARS=${CINEMAP_IMPORT_YEARS:-5})…"
  bundle exec rails cinemap:import_recent
fi
