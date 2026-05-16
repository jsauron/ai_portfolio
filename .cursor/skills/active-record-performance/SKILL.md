---
name: active-record-performance
description: Optimise les performances ActiveRecord en détectant et corrigeant les N+1, en appliquant includes/preload, select/pluck, find_each, indexing, scopes et caching. Utiliser quand l'utilisateur demande une optimisation de requêtes Rails, une analyse de pages/endpoints lents, une revue de performance base de données, ou des bonnes pratiques ActiveRecord.
disable-model-invocation: true
---

# ActiveRecord Performance

## Scope

Utiliser ce skill pour auditer ou implémenter des patterns d'accès ActiveRecord performants dans du code Rails.

## Core Topics

- N+1
- includes/preload
- select/pluck
- find_each
- indexing
- scopes
- caching

## Performance Workflow

1. Identifier d'abord les zones lentes :
   - lister les endpoints/actions avec un temps de réponse élevé
   - inspecter les SQL répétés dans les logs
   - confirmer si la latence vient de la base ou du rendu

2. Corriger les N+1 :
   - détecter les boucles qui accèdent aux associations sans préchargement
   - utiliser `includes` pour le préchargement le plus courant
   - utiliser `preload` quand des requêtes séparées sont plus sûres
   - utiliser `eager_load` uniquement si un comportement de type `LEFT OUTER JOIN` est nécessaire

3. Réduire les données chargées :
   - utiliser `select` pour limiter les colonnes chargées en modèle
   - utiliser `pluck` quand seules des valeurs scalaires sont nécessaires
   - éviter `SELECT *` sur les grosses tables

4. Traiter les gros volumes par lots :
   - remplacer `.each` sur de grandes relations par `find_each` ou `in_batches`
   - garder les effets de bord idempotents si possible
   - éviter de charger toute la table en mémoire

5. Renforcer la stratégie d'indexation :
   - ajouter des index sur les colonnes utilisées dans `where`, `order` et `join`
   - ajouter des index composés pour les filtres multi-colonnes fréquents
   - valider l'utilité des index avec des plans de requêtes si possible

6. Standardiser les scopes :
   - extraire les chaînes `where/order` répétées dans des scopes nommés
   - garder des scopes composables et sans effet de bord
   - éviter l'orchestration métier dans les scopes

7. Appliquer le cache de manière maîtrisée :
   - mettre en cache les lectures coûteuses avec des clés stables
   - utiliser une stratégie d'expiration simple (`expires_in`, clés versionnées)
   - ne jamais mettre en cache des données sensibles sans un scope de clé correct

## Review Checklist

- Les risques N+1 dans les boucles et serializers sont supprimés
- La stratégie de chargement d'associations (`includes` vs `preload`) est explicite
- Les requêtes lourdes évitent les colonnes inutiles (`select`/`pluck`)
- Le traitement de gros volumes utilise `find_each`/lots
- Les index manquants en base sont identifiés et proposés
- Les patterns de requêtes répétées sont extraits dans des scopes/query objects
- Les opportunités de cache sont évaluées sur les lectures coûteuses

## Quick Patterns

### N+1 fix

```ruby
# mauvais
products = Product.limit(100)
products.each { |product| product.brand.name }

# bon
products = Product.includes(:brand).limit(100)
products.each { |product| product.brand.name }
```

### select/pluck

```ruby
# charger un sous-ensemble de colonnes
Product.select(:id, :name, :price_cents).where(active: true)

# charger uniquement des valeurs scalaires
Product.where(active: true).pluck(:id, :name)
```

### find_each

```ruby
Product.where(active: true).find_each(batch_size: 1000) do |product|
  ProductReindexService.call(product:)
end
```

## Output Expectations

Lors de l'application de ce skill, fournir :
- les causes racines des problèmes de performance
- des changements de code concrets pour les corriger
- des recommandations d'index pour les requêtes concernées
- des étapes de validation (`EXPLAIN`, logs, métriques avant/après) quand c'est faisable
