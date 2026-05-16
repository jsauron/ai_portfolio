#!/usr/bin/env bash
set -euo pipefail

# Ensure deterministic gems in deploy context.
bundle config set deployment 'true'
bundle config set without 'development test'
bundle install --jobs 4 --retry 3

bundle exec rails assets:precompile
bundle exec rails assets:clean
