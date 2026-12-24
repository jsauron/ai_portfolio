# Jeanne Sauron · Portfolio IA

**Quelle part d’une décision peut-on confier à un modèle de langage ?** Du choix d’une plateforme e-commerce à la recherche d’un produit en stock, mes démos montrent comment associer l’IA aux données et aux règles métier qui permettent de vérifier le résultat.

| Démo | Question métier | Approche |
|---|---|---|
| [Cadrage B2B](#cadrage-b2b) | Quelle plateforme e-commerce choisir pour une migration ? | Aide à la décision, critères pondérés et RAG optionnel |
| [Assistant e-commerce](#assistant-e-commerce) | Quels produits respectent le budget du client et sont en stock ? | IA conversationnelle et appel d’outils |
| [Urban Assist](#urban-assist) | Quelles communes étudier pour un budget donné ? | Requête en langage naturel et calculs sur données immobilières |
| [CinéMap](#cinémap) | Sur quelles plateformes retrouver les films d’une année ? | Intégration d’API et cartographie interactive |

![Accueil du portfolio de Jeanne Sauron et aperçu du comparateur B2B](docs/screenshots/accueil.png)

## Cadrage B2B

**Un distributeur équipé de Sage X3 veut ouvrir un portail de commandes avec des tarifs négociés par client.** Faut-il privilégier la rapidité de lancement ou l’intégration avec l’ERP ?

Dans `/cadrage-ecommerce`, faites varier le poids de ces deux critères à budget constant et observez l’effet sur le classement. Les trois autres critères couvrent les fonctions B2B, la gestion des informations produit et le coût total de possession.

![Formulaire de cadrage du projet e-commerce B2B](docs/screenshots/cadrage-ecommerce.png)

En mode classique, le [comparateur](app/services/framing_benchmark_service.rb) part d’une grille de référence pour OroCommerce, BigCommerce B2B, Shopify Plus et Adobe Commerce. Rails ajuste les notes selon le contexte du projet et calcule le total pondéré.

**Que disent les éditeurs sur l’intégration avec l’ERP ?** Le [mode RAG optionnel](app/controllers/framing_controller.rb), propre au comparateur B2B, recherche des extraits dans les documents indexés, dont les [guides des éditeurs](config/benchmark_official_sources.yml). Le modèle s’appuie sur ces passages pour justifier ses notes. Rails calcule le classement et affiche les sources avec la mention **RAG + IA**.

<details>
<summary>Architecture du comparateur et évaluation de la recherche</summary>

L’[orchestrateur RAG](app/services/cadrage_benchmark/rag_orchestrator_service.rb) (*Retrieval-Augmented Generation*) combine recherche vectorielle et règles métier. Ce mode nécessite `USE_RAG_BENCHMARK=true`, GitHub Models et des documents indexés.

```mermaid
flowchart TD
    A["Besoins et contraintes du projet"] -->|Mode classique| B["Grille de référence"]
    A -->|Mode RAG| C["Recherche documentaire avec pgvector"]
    C --> D["Sélection des solutions et des extraits"]
    D --> E["Notes et justifications du modèle par critère"]
    C -->|Aucun extrait| B
    D -->|Aucune solution| B
    E -->|Échec du traitement| B
    B --> F["Ajustements et pondération dans Rails"]
    E --> F
    F --> G["Classement et recommandation"]
```

La [recherche](app/services/cadrage_benchmark/retrieval_service.rb) classe les extraits par distance cosinus. Le [service de sélection](app/services/cadrage_benchmark/candidate_discovery_service.rb) identifie les solutions à comparer. Le [modèle](app/services/cadrage_benchmark/rag_scoring_service.rb) doit justifier chaque note à partir des extraits. Rails complète les notes absentes avec la grille de référence ou, à défaut, 3 sur 5.

[Évaluation hors ligne de la recherche documentaire](benchmarks/offline/README.md) · Le test compare deux formulations de requête et mesure la pertinence des passages retrouvés. La qualité de la recommandation finale reste à évaluer séparément.

</details>

## Assistant e-commerce

Dans `/assistant`, demandez **« Quelles chaussures de running coûtent moins de 70 € ? »** puis **« Lesquelles sont en stock ? »** Le conseiller peut aussi suivre une commande sans quitter la conversation.

L’[assistant](app/services/assistant_chat_service.rb) conserve le contexte de la demande. Le [routeur](app/services/tool_router.rb) choisit un outil directement ou avec l’aide du modèle. Rails interroge le catalogue et les commandes de démonstration dans PostgreSQL pour fournir les quantités et les statuts.

![Assistant avec raccourcis de recherche et champ de discussion](docs/screenshots/assistant.png)

## Urban Assist

**« Avec 150 000 €, quelle surface puis-je envisager dans différentes communes de Bretagne ? »** Dans `/urban-assist`, comparez les estimations et gardez les communes à approfondir dans vos favoris.

L’[assistant](app/services/urban_assist/llm_chat_service.rb) transmet la zone et le budget à [CommunesTool](app/tools/communes_tool.rb). Rails divise le budget par le prix au m² retenu pour chaque commune. Les [données DVF et INSEE](db/data/communes_22_24_achat_locatif_insee.csv) couvrent 2022 à 2024 et donnent un repère historique.

![Espace Urban Assist avec nouvelle recherche, historique et favoris](docs/screenshots/urban-assist.png)

## CinéMap

**Quels films sortis la même année peut-on regarder en France ?** Dans `/cinemap`, explorez une sélection par pays de production et ouvrez une fiche pour consulter les offres de streaming disponibles lors de l’import.

Rails [importe les films de TMDB](app/services/cinemap/fetch_tmdb_movies_service.rb) à la demande, puis [Mapbox les affiche sur la carte](app/javascript/controllers/cinemap_map_controller.js). Cette démo nécessite les clés TMDB et Mapbox.

## Architecture et protection des démos

Rails 8.1, Hotwire et PostgreSQL forment le socle commun. RubyLLM prend en charge les échanges conversationnels. Les [quotas quotidiens](app/services/llm_usage_limiter.rb) limitent les appels OpenAI et Rack::Attack contrôle la fréquence des requêtes. Cloudflare Turnstile complète ces contrôles lorsque ses deux clés sont configurées.

---

<p align="center"><a href="https://github.com/jsauron">GitHub</a> · AI Solutions Engineer · <a href="https://www.linkedin.com/in/jeanne-sauron/">LinkedIn</a></p>

<p align="center">Made with 🤍 by Jeanne Sauron</p>
