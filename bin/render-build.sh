#!/usr/bin/env bash
set -o errexit

echo "DATABASE_URL is set: ${DATABASE_URL:+yes}"
echo "RAILS_ENV: $RAILS_ENV"

bundle config set --local without 'development test'
bundle install
bundle exec rails assets:precompile
bundle exec rails db:migrate
bundle exec rails db:migrate:queue
bundle exec rails db:migrate:cache
bundle exec rails db:migrate:cable
