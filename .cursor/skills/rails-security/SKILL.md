---
name: rails-security
description: Renforce la securite Rails sur controllers, policies, middleware et APIs avec strong params, Pundit, rack-attack, CSRF, SecureHeaders/CSP/HSTS, sanitize/html_escape, prevention SQL injection, lockbox/blind_index, secrets/env, rate limiting et API protection. Utiliser lors d'implementation, refactor ou review securite d'une app Rails.
disable-model-invocation: true
---

# Rails Security

## But

Appliquer une baseline securite Rails claire avant merge et verifier qu'aucun endpoint sensible n'est expose.

## Quand utiliser cette skill

- Audit securite d'une app Rails.
- Ajout/modification d'un controller ou endpoint API.
- Integrations externes (paiement, OAuth, LLM, webhooks).
- Revue pre-release ou pre-production.

## Controles obligatoires

1. strong params
2. Pundit
3. rack-attack
4. CSRF
5. SecureHeaders
6. CSP
7. HSTS
8. sanitize/html_escape
9. SQL injection
10. lockbox
11. blind_index
12. secrets/env
13. rate limiting
14. API protection

## Workflow implementation/review

Copier cette checklist et la cocher pendant la tache:

```markdown
Rails Security Progress
- [ ] Etape 1: Verifier write endpoints (strong params + Pundit)
- [ ] Etape 2: Durcir input et requetes (sanitize/html_escape + SQL injection)
- [ ] Etape 3: Durcir HTTP security (CSRF + SecureHeaders + CSP + HSTS)
- [ ] Etape 4: Proteger secrets et donnees (secrets/env + lockbox + blind_index)
- [ ] Etape 5: Limiter abus API (rack-attack + rate limiting + API protection)
```

### Etape 1 - Controllers et autorisation

1. strong params:
   - Require and permit explicit keys in every mutating controller action.
   - Never pass raw `params` to model/service creation or update.

2. Pundit:
   - Authorize sensitive actions with `authorize`.
   - Scope collection reads with `policy_scope`.
   - Never trust client-provided role/ownership fields.

### Etape 2 - Input safety et requetes

3. sanitize/html_escape:
   - Escape any user or LLM content rendered in HTML.
   - Sanitize rich content inputs before rendering.

4. SQL injection:
   - Use ActiveRecord placeholders and query chaining.
   - Reject string interpolation in `where`, `order`, and SQL fragments using user input.

### Etape 3 - Transport et headers

5. CSRF:
   - Keep CSRF protection enabled for session-based flows.
   - For API endpoints, use token-based auth and explicit forgery strategy.

6. SecureHeaders + CSP + HSTS:
   - Define a strict CSP and only allow required origins.
   - Enforce HSTS and HTTPS in production.
   - Add defensive headers (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`).

### Etape 4 - Donnees sensibles

7. lockbox + blind_index:
   - Encrypt sensitive fields at rest with `lockbox`.
   - Use `blind_index` for searchable encrypted attributes.

8. secrets/env:
   - Store API keys and credentials in env vars or Rails credentials.
   - Never commit secrets or expose them in logs/errors.

### Etape 5 - Protection anti-abus

9. rack-attack + rate limiting:
   - Protect login and LLM/API endpoints with throttles.
   - Throttle by IP and/or user key depending on endpoint risk.

10. API protection:
   - Require authentication for sensitive routes.
   - Validate input size/shape before external API calls.
   - Return generic error messages in production.

## Quick Security Checklist

- strong params on all write endpoints
- Pundit policy + policy_scope applied where needed
- CSRF strategy matches auth mode (session vs token)
- SecureHeaders configured with strict CSP + HSTS
- User/LLM content escaped or sanitized before rendering
- No SQL built from interpolated user input
- Sensitive data encrypted with lockbox (+ blind_index if searchable)
- Secrets loaded from env/credentials only
- rack-attack and rate limiting active on auth and expensive routes
- API protection covers auth, input validation, and safe errors

## Format de sortie attendu

Quand la skill est utilisee pour une review:

1. Critical risks first (must fix before merge)
2. Medium risks (should fix soon)
3. Hardening opportunities (nice to have)
4. Minimal concrete patch suggestions per issue
