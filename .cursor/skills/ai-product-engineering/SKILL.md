---
name: ai-product-engineering
description: Guide AI product engineering delivery with iterative shipping, modular architecture, maintainability, scalable UX, AI-native workflows, and pragmatic decision making. Use when building or refactoring product features that integrate AI capabilities while avoiding overengineering.
disable-model-invocation: true
---

# AI Product Engineering

## Scope

Use this skill to design, build, and review AI product features with strong product outcomes and sustainable code quality.

Très important pour TOI

## Core Principles

- iterative shipping
- modularity
- maintainability
- scalable UX
- AI-native workflows
- pragmatic decisions
- avoid overengineering

## Default Workflow

1. Start with the smallest valuable slice and ship it quickly.
2. Keep architecture modular so features can evolve without heavy rewrites.
3. Make maintainability explicit: clear ownership, low coupling, predictable interfaces.
4. Design UX patterns that remain clear and performant as data, users, and feature scope grow.
5. Build AI-native workflows around reliability, observability, and user trust.
6. Choose pragmatic solutions that fit current constraints before scaling complexity.
7. Reject speculative abstractions until a real repeated need appears.

## Decision Rules

- Prefer "simple now, extensible later" over "perfect but delayed."
- Add abstraction only after the second concrete use case.
- Keep the critical path observable with logs and measurable outcomes.
- Trade elegance for shipping speed only when rollback is easy and safe.
- If a decision increases complexity, document the concrete product benefit.

## Review Checklist

- Is the feature shipped in iterative milestones?
- Is each module focused on one responsibility?
- Is the codebase easier to maintain after this change?
- Does the UX hold up for larger datasets and longer sessions?
- Does the AI workflow include fallback/error handling and clear user feedback?
- Are choices pragmatic for current product stage?
- Was unnecessary complexity avoided?
