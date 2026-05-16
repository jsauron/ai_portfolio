---
name: render-deployment
description: Build and validate Render deployment configuration for Rails apps, including render.yaml, render-build.sh, health checks, environment variables, staging/production separation, DATABASE_URL wiring, worker setup, and deploy hygiene. Use when the user asks about Render deploys, Render config, staging/prod setup, or production readiness on Render.
disable-model-invocation: true
---

# Render Deployment

Use this skill to create or review a production-ready Render deployment setup for a Rails app.

## Scope

Tu y mets :
- render.yaml
- render-build.sh
- health checks
- env vars
- staging/prod separation
- DATABASE_URL
- worker setup
- deploy hygiene

## Workflow

Copy this checklist and keep it updated:

```md
Render Deployment Progress
- [ ] 1) Audit current deploy files and runtime assumptions
- [ ] 2) Add or update render.yaml (web + worker + env groups)
- [ ] 3) Add or update bin/render-build.sh
- [ ] 4) Verify health check endpoint and service config
- [ ] 5) Validate env vars and DATABASE_URL usage
- [ ] 6) Ensure staging/prod separation
- [ ] 7) Run deploy hygiene checks before handoff
```

## 1) `render.yaml` baseline

Create or update `render.yaml` with:
- A web service for Rails
- A worker service when background jobs exist
- Distinct staging and production services or env groups
- Build/start commands aligned with Rails version
- Health check path (`/up` by default on Rails 7.1+)

Prefer explicit env var declarations for required runtime keys, and never hardcode secrets.

## 2) `bin/render-build.sh` baseline

Ensure `bin/render-build.sh` is executable and idempotent. Baseline flow:
1. Install dependencies (`bundle install`)
2. Prepare DB tasks required at build/release time
3. Precompile assets
4. Exit non-zero on failure (`set -euo pipefail`)

If migrations should run at release only, keep that policy consistent in `render.yaml`.

## 3) Health checks

- App must expose a fast, dependency-light health endpoint
- `render.yaml` health check path must match the Rails route
- Avoid heavy DB or external API calls in the health action

Default target: `/up`.

## 4) Env vars and `DATABASE_URL`

- Read DB config from `ENV["DATABASE_URL"]`
- Do not commit secrets (`RAILS_MASTER_KEY`, API keys, tokens)
- Define required env vars for both staging and production
- Keep optional vars documented with safe defaults

Never embed secrets in `render.yaml` values committed to git.

## 5) Staging vs Production separation

Enforce strict separation:
- Different services (or clearly separated env groups)
- Different databases
- Different credentials and API keys
- Different domain/host settings

Do not let staging point to production `DATABASE_URL`.

## 6) Worker setup

If async jobs are used:
- Add a worker service in `render.yaml`
- Use the correct worker start command (for example Sidekiq)
- Ensure worker has required env vars and DB access
- Confirm queue adapter matches runtime command

## 7) Deploy hygiene

Before shipping:
- Confirm `render.yaml` is valid and consistent with app commands
- Confirm `bin/render-build.sh` exists, is executable, and fails fast
- Confirm health check path returns success in deployed env
- Confirm staging deploy works before production deploy
- Confirm migrations and rollback strategy are documented

## Output Format

When applying this skill, return:
1. Files created/updated
2. Key config decisions
3. Risk checks performed
4. Next command(s) to run for verification
