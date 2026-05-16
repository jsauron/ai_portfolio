---
name: llm-engineering
description: Encadre l'implementation LLM en production avec prompt structure, fallback, timeout, retry/backoff, prompt files, token cost awareness, circuit breaker, logging, GitHub Models API, BenchmarkChunk, neighbor et vector search. Use when the user asks for IA/LLM features, prompt engineering, RAG/vector search, reliability hardening, cost/token optimization, or refactoring services using GithubModelsClient and BenchmarkChunk.
---

# LLM Engineering

## Scope

Utiliser ce skill pour concevoir, implémenter ou reviewer des integrations LLM robustes pour ce projet Rails.

Tres important pour TON projet.

## Core Topics

- prompt structure
- fallback
- timeout
- retry/backoff
- prompt files
- token cost awareness
- circuit breaker
- logging
- GitHub Models API
- BenchmarkChunk
- neighbor
- vector search

## Default Architecture

1. Isoler tous les appels LLM dans des services dedies (`app/services/` ou `app/services/llm/`).
2. Utiliser des prompt files (ou constantes dediees), jamais des prompts longs inline.
3. Definir un timeout explicite pour chaque appel reseau.
4. Ajouter retry avec backoff sur erreurs transitoires (rate limit, timeouts, 5xx).
5. Ajouter un fallback deterministe (message degrade, cache, ou provider secondaire).
6. Proteger les appels critiques avec un circuit breaker.
7. Logger les metadonnees utiles sans exposer de contenu sensible.
8. Suivre le cout tokens et limiter la fenetre de contexte.

## Prompt Structure Rules

- Garder un format stable:
  - role system: contraintes, ton, garde-fous
  - role user: demande metier et contexte utile
  - role assistant attendu: format de sortie strict
- Delimiter clairement les sections (`Contexte`, `Objectif`, `Contraintes`, `Output`).
- Forcer un schema de sortie (JSON ou bullets) quand le parsing est requis.
- Sanitizer les inputs utilisateur avant interpolation pour reduire la prompt injection.
- Limiter la taille du prompt et tronquer proprement les historiques trop longs.

## Prompt Files

- Stocker les prompts dans des fichiers dedies (`app/prompts/`) ou constantes versionnees.
- Nommer les prompts par cas d'usage (`benchmark_comparison_prompt`, `shopping_reco_prompt`).
- Injecter uniquement les variables necessaires.
- Versionner les changements de prompt avec une note de raison ("pourquoi").

## Reliability Workflow

1. **Timeout**
   - definir un timeout court et explicite par requete
   - retourner une erreur metier propre en cas de depassement

2. **Retry/Backoff**
   - retry uniquement sur erreurs transitoires
   - utiliser un backoff exponentiel avec jitter
   - limiter le nombre de tentatives (ex: 2 a 3)

3. **Fallback**
   - si l'appel principal echoue: basculer sur un fallback prevu
   - fallback possible: reponse degradee, cache, ou provider alternatif
   - ne jamais renvoyer d'erreur brute provider au client final

4. **Circuit Breaker**
   - ouvrir le circuit apres une serie d'echecs rapproches
   - en etat ouvert: court-circuiter et utiliser fallback
   - refermer apres cooldown + succes de verification

## Token Cost Awareness

- Estimer le budget tokens avant appel (input + output max).
- Limiter `max_tokens` selon le besoin reel.
- Reduire le contexte: sliding window, resumee, ou retrieval cible.
- Monitorer le cout par fonctionnalite (shopping vs benchmark).
- Eviter les doubles appels inutiles sur le meme contexte.

## Logging Rules

- Logger:
  - provider/model
  - latence
  - nombre de retries
  - statut circuit breaker
  - estimation tokens/cout
- Ne pas logger:
  - secrets
  - donnees personnelles
  - prompts/reponses complets en production
- En dev, autoriser un logging detaille avec redaction des champs sensibles.

## GitHub Models API Defaults

- Provider principal benchmark B2B: `GithubModelsClient`.
- Authentification via variable d'environnement (`GITHUB_TOKEN`).
- Definir timeout, retry/backoff et fallback autour du client.
- Normaliser les erreurs provider en erreurs metier homogenes.

## BenchmarkChunk / Neighbor / Vector Search

- Source semantique benchmark: `BenchmarkChunk` avec pgvector.
- Utiliser la gem `neighbor` pour la recherche vectorielle.
- Workflow retrieval:
  1. generer embedding de la requete
  2. chercher les chunks les plus proches (k limite)
  3. reranker/filtrer si necessaire
  4. injecter uniquement les passages utiles dans le prompt
- Valider pertinence et cout: plus de chunks n'est pas toujours meilleur.

## Review Checklist

- Prompt structure claire et stable
- Prompt files externalises et versionnables
- Timeout explicite configure
- Retry/backoff borne et cible sur erreurs transitoires
- Fallback implemente et teste
- Circuit breaker configure sur les appels critiques
- Logging utile sans fuite de donnees sensibles
- Token cost awareness appliquee (budget + limites)
- Integration GitHub Models API securisee via `GITHUB_TOKEN`
- Retrieval vector search base sur `BenchmarkChunk` + `neighbor`
