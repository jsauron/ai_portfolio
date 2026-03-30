#!/usr/bin/env bash
set -o errexit

bundle config set --local without 'development test'
bundle install
bundle exec rails assets:precompile
bundle exec rails db:migrate
