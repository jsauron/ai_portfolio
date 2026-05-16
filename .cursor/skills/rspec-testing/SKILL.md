---
name: rspec-testing
description: Structure et fiabilise une strategie de tests RSpec Rails avec service specs, model specs, request specs, WebMock, VCR, FactoryBot, shoulda-matchers, SimpleCov et conventions de nommage. Use when the user asks to add, review, refactor, or standardize RSpec tests in this project.
disable-model-invocation: true
---

# RSpec Testing

## Scope

Utiliser ce skill pour implementer ou revoir les tests RSpec de ce projet Rails de maniere coherente et maintenable.

## Core Topics

- service specs
- model specs
- request specs
- webmock
- VCR
- FactoryBot
- shoulda-matchers
- simplecov
- naming conventions

## Folder Targets

- `spec/services` pour les services objects
- `spec/models` pour les model specs
- `spec/requests` pour les request specs
- `spec/factories` pour les factories FactoryBot
- `spec/support` pour la configuration partagée (webmock, VCR, shoulda-matchers)

## Default Workflow

1. Identifier le type de spec a ecrire: service, model ou request.
2. Creer ou reutiliser les factories minimales necessaires.
3. Isoler les appels externes avec WebMock et/ou VCR.
4. Ecrire des exemples lisibles avec un `describe/context/it` explicite.
5. Verifier la couverture de cas nominal, edge cases et erreurs.
6. Lancer les specs ciblees puis la suite complete.

## service specs

- Tester une unite metier a la fois.
- Stubber les dependances externes (API, jobs, services tiers).
- Verifier les retours attendus et les erreurs metier.
- Eviter les assertions fragiles sur l'implementation interne.

## model specs

- Couvrir validations, associations et scopes critiques.
- Utiliser shoulda-matchers pour les validations/associations standards.
- Ajouter des specs explicites pour les regles metier non triviales.

## request specs

- Tester les endpoints via HTTP (status, body, effets de bord).
- Verifier les cas d'erreur (params invalides, ressources absentes, auth si applicable).
- Eviter de tester la vue; se concentrer sur contrat API/controleur.

## webmock

- Bloquer les appels reseau reels en test.
- Stubber les endpoints externes avec payload minimal realiste.
- Verifier method, url et body quand c'est important pour le comportement.

## VCR

- Utiliser VCR pour scenarios d'integration HTTP repetables.
- Nommer les cassettes selon domaine + cas d'usage.
- Ne pas enregistrer de secrets dans les cassettes.
- Re-enregistrer uniquement quand le contrat externe change.

## FactoryBot

- Construire des factories simples, composees et lisibles.
- Utiliser des traits pour varier les etats metier.
- Eviter les factories surchargees qui cachent l'intention des tests.

## shoulda-matchers

- Preferer shoulda-matchers pour validations/associations standards.
- Completer avec des specs custom quand la regle metier depasse le standard.

## simplecov

- Activer SimpleCov au demarrage de la suite.
- Suivre en priorite la couverture des services critiques.
- Utiliser la couverture comme signal, pas comme objectif unique.

## naming conventions

- Fichiers: `*_spec.rb`
- `describe`: classe ou endpoint cible
- `context`: condition metier claire
- `it`: phrase lisible commencant par "returns", "creates", "rejects", "raises" ou "responds"
- Nommer les variables de test de facon explicite, sans abreviations cryptiques

## Quick Checklist

- [ ] type de spec adapte (service/model/request)
- [ ] factories minimales et lisibles
- [ ] appels externes stubs avec webmock ou VCR
- [ ] assertions sur comportement, pas sur details internes
- [ ] naming conventions respectees
- [ ] couverture simplecov verifiee sur le perimetre modifie
