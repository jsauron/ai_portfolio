#!/usr/bin/env bash
# Migrations base primaire (Urban Assist, DVF, etc.) avant chaque déploiement Render.
set -o errexit

bundle exec rails db:prepare
