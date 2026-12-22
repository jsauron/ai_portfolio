# Jeanne Sauron · Portfolio IA

Quatre applications Rails pour explorer des décisions concrètes, du choix d’une plateforme e-commerce à la recherche d’une commune. Chaque démo associe une interface à des données que l’on peut interroger ou comparer.

[Assistant e-commerce](#assistant-e-commerce) · [Urban Assist](#urban-assist) · [Cadrage B2B](#cadrage-b2b) · [CinéMap](#cinémap) · [Installation](#installation)

![Accueil du portfolio de Jeanne Sauron et aperçu du benchmark B2B](docs/screenshots/accueil.png)

## Assistant e-commerce

Dans `/assistant`, choisissez **Ruptures & stocks** ou posez une question comme « Quelles chaussures de running coûtent moins de 70 € ? ». Enchaînez avec « Lesquelles sont en stock ? » pour préciser votre recherche.

Le service utilise des outils qui interrogent le catalogue et les commandes de démonstration dans PostgreSQL. Les raccourcis permettent aussi de consulter les ventes ou de suivre une commande.

![Assistant avec raccourcis de recherche et champ de discussion](docs/screenshots/assistant.png)

## Urban Assist

Ouvrez `/urban-assist` et essayez « Je cherche une commune en Bretagne pour un investissement locatif. Quel est le prix moyen au m² ? ». Précisez votre budget, puis enregistrez les communes à comparer dans les favoris.

Les données proviennent du [fichier communal DVF et INSEE](db/data/communes_22_24_achat_locatif_insee.csv) chargé lors de l’installation. Elles couvrent 2022 à 2024. Les prix sont donc des repères historiques.

![Espace Urban Assist avec nouvelle recherche, historique et favoris](docs/screenshots/urban-assist.png)

## Cadrage B2B

Depuis l’accueil, cliquez sur **Tester l’outil** dans la section du benchmark e-commerce. Décrivez le projet et ses contraintes pour comparer des solutions comme Shopify, Magento et Salesforce Commerce Cloud.

Le mode optionnel `USE_RAG_BENCHMARK=true` utilise pgvector pour retrouver les éléments du référentiel pertinents avant la génération de la recommandation.

![Formulaire de cadrage du projet e-commerce B2B](docs/screenshots/cadrage-ecommerce.png)

## CinéMap

Dans `/cinemap`, choisissez une année pour explorer les films sur une carte. TMDB fournit les informations sur les films et Mapbox affiche la carte. Sans les deux clés, la démo renvoie vers l’accueil.

## Architecture et protection des démos

Rails 8.1 sert les pages avec Hotwire (Turbo et Stimulus). PostgreSQL stocke les données métier et les vecteurs de recherche. RubyLLM permet d’utiliser OpenAI ou GitHub Models.

Les appels IA sont soumis à des quotas quotidiens par session, par adresse IP et pour l’ensemble de l’application. Rack::Attack limite la fréquence des requêtes. Cloudflare Turnstile complète ces contrôles lorsque ses deux clés sont configurées.

## Installation

Prévoyez Ruby 3.3.5, Bundler et un serveur PostgreSQL avec les extensions `vector` (pgvector) et `unaccent`. Le rôle local doit pouvoir créer la base et activer les extensions.

```sh
bundle install
cp -n .env.example .env
bin/rails db:prepare
bin/dev
```

Ouvrez [localhost:3000](http://localhost:3000). Sur une base neuve, la préparation charge les données de démonstration. Sur une base existante, utilisez `bin/rails db:seed` si nécessaire.

### Configuration locale

Renseignez uniquement les services à essayer dans `.env`, puis redémarrez le serveur. Le [modèle de configuration](.env.example) détaille les options et les quotas.

| Fonction | Variables |
| --- | --- |
| Réponses IA | `OPENAI_API_KEY` |
| CinéMap | `TMDB_API_KEY` et `MAPBOX_ACCESS_TOKEN` public limité aux domaines autorisés |
| Contact en production | `SMTP_USERNAME` et `SMTP_PASSWORD` |
| Protection des formulaires IA | `TURNSTILE_SITE_KEY` et `TURNSTILE_SECRET_KEY` |

Conservez les secrets côté serveur. En production, laissez `ASSISTANT_CATALOG_CRUD` désactivé pour empêcher les visiteurs de modifier le catalogue.

### Vérifications

```sh
bundle exec rspec
bin/brakeman
bin/bundler-audit check
```

## Autrice

[Jeanne Sauron](https://github.com/jsauron) · AI Solutions Engineer · [LinkedIn](https://www.linkedin.com/in/jeanne-sauron/)
