# Jeanne Sauron · Portfolio IA

**Comment passer d’une question métier à une décision que l’on peut expliquer ?** Ces quatre applications Rails explorent trois façons d’y parvenir, de la recherche d’un produit en stock au choix d’une plateforme e-commerce B2B.

| Compétence | Démonstration |
|---|---|
| **Conversational AI & Tool Calling** | [Interroger un catalogue et suivre une commande](#assistant-e-commerce) en conservant le contexte de la conversation. |
| **Retrieval-Augmented Generation & Decision Support** | [Comparer des plateformes B2B](#cadrage-b2b) à partir de documents et de critères métier pondérés. |
| **Data-Driven AI Applications** | [Explorer les prix immobiliers](#urban-assist) avec un assistant et [cartographier des films](#cinémap) à partir de données structurées. |

![Accueil du portfolio de Jeanne Sauron et aperçu du benchmark B2B](docs/screenshots/accueil.png)

## Assistant e-commerce

Dans `/assistant`, choisissez **Ruptures & stocks** ou posez une question comme « Quelles chaussures de running coûtent moins de 70 € ? ». Enchaînez avec « Lesquelles sont en stock ? » pour préciser votre recherche.

L’[assistant](app/services/assistant_chat_service.rb) rattache les relances courtes à la recherche précédente. Si l’intention est reconnue, le [routeur](app/services/tool_router.rb) peut appeler directement un outil. Sinon, le modèle peut proposer l’outil à utiliser. Rails exécute la requête sur les données de démonstration dans PostgreSQL et met en forme les résultats du catalogue. Les quantités disponibles viennent ainsi de la base.

![Assistant avec raccourcis de recherche et champ de discussion](docs/screenshots/assistant.png)

## Urban Assist

Ouvrez `/urban-assist` et essayez « Je cherche une commune en Bretagne pour un investissement locatif. Quel est le prix moyen au m² ? ». Précisez votre budget, puis enregistrez les communes à comparer dans les favoris.

Le modèle appelle [CommunesTool](app/tools/communes_tool.rb) avec une zone, des filtres et un critère de tri. L’outil peut par exemple traduire un budget et une surface cible en plafond au m² avant de comparer les communes.

Les données proviennent du [fichier communal DVF et INSEE](db/data/communes_22_24_achat_locatif_insee.csv). Elles couvrent 2022 à 2024. Les prix sont donc des repères historiques.

![Espace Urban Assist avec nouvelle recherche, historique et favoris](docs/screenshots/urban-assist.png)

## Cadrage B2B

Depuis l’accueil, cliquez sur **Tester l’outil** dans la section du benchmark e-commerce. Décrivez le projet et ses contraintes pour comparer des solutions comme Shopify, Magento et Salesforce Commerce Cloud.

Une entreprise peut privilégier une mise en ligne rapide ou accorder plus de poids à l’intégration avec son ERP. Modifiez ces priorités pour observer leur effet sur le classement. Les cinq critères couvrent les fonctions B2B, la gestion des informations produit, l’intégration ERP, le délai de lancement et le coût total de possession.

![Formulaire de cadrage du projet e-commerce B2B](docs/screenshots/cadrage-ecommerce.png)

### Du besoin métier à la recommandation

Avec `USE_RAG_BENCHMARK=true`, l’[orchestrateur RAG](app/services/cadrage_benchmark/rag_orchestrator_service.rb) sépare l’analyse des extraits par le modèle et le calcul du classement dans Rails.

```mermaid
flowchart TD
    A["Secteur, budget, outils et besoins"] --> B["Recherche vectorielle et filtres · pgvector"]
    B --> C["Solutions candidates · extraits et catalogue"]
    C --> D["Évaluation par critère · LLM et sortie JSON"]
    D --> E["Ajustements et pondération · Rails"]
    A -->|Mode classique| F["Matrice de référence"]
    B -->|Aucun extrait| F
    C -->|Aucun candidat| F
    D -->|Échec du traitement| F
    F --> E
    E --> G["Classement et recommandation"]
```

1. La [recherche](app/services/cadrage_benchmark/retrieval_service.rb) classe les passages par distance cosinus. Si moins de cinq passages subsistent, elle élargit la recherche sans les filtres de source ou de solution.
2. Le [service de sélection](app/services/cadrage_benchmark/candidate_discovery_service.rb) retient jusqu’à huit solutions. Le [modèle](app/services/cadrage_benchmark/rag_scoring_service.rb) reçoit jusqu’à cinq extraits par solution, limités à 400 tokens chacun. Il doit justifier chaque note et laisser le score vide si les sources ne couvrent pas le critère.
3. Pour une note absente, Rails reprend la valeur de référence ou 3 sur 5 à défaut. Le [moteur de décision](app/services/framing_benchmark_service.rb) applique les ajustements métier et les poids normalisés. En mode RAG, le résultat inclut les extraits et les références documentaires à consulter pour examiner la recommandation.

## Mesurer la recherche documentaire

**Faut-il rappeler les cinq critères de décision dans chaque recherche ?** Sur 36 questions B2B fictives, le premier extrait est pertinent dans 12 cas avec le contexte complet et dans 28 cas quand on retire la liste générique des critères. La question et les 18 fiches restent identiques.

| Recherche locale | Rappel@3 | Précision@3 | MRR@3 |
|---|---:|---:|---:|
| Avec la liste de critères | 44,4 % | 16,7 % | 0,417 |
| Sans la liste de critères | 66,7 % | 27,8 % | 0,792 |

Le [banc d’essai](benchmarks/offline/README.md) utilise le service Rails et pgvector avec une représentation lexicale TF-IDF locale. Il renvoie le premier extrait tel quel. L’effet observé reste à vérifier avec les embeddings et la génération du modèle distant avant de modifier l’application.

## CinéMap

Dans `/cinemap`, choisissez une année pour explorer les films sur une carte. TMDB fournit les informations sur les films et Mapbox affiche la carte. Sans les deux clés, la démo renvoie vers l’accueil.

## Architecture et protection des démos

Rails 8.1 sert les pages avec Hotwire (Turbo et Stimulus). PostgreSQL stocke les données métier et les vecteurs de recherche. RubyLLM permet d’utiliser OpenAI ou GitHub Models.

Les [quotas quotidiens OpenAI](app/services/llm_usage_limiter.rb) s’appliquent à l’application, à la session et à l’adresse IP lorsque ces identifiants sont disponibles. Rack::Attack limite la fréquence des requêtes. Cloudflare Turnstile complète ces contrôles lorsque ses deux clés sont configurées.

---

<p align="center"><a href="https://github.com/jsauron">GitHub</a> · AI Solutions Engineer · <a href="https://www.linkedin.com/in/jeanne-sauron/">LinkedIn</a></p>

<p align="center">Made with 🤍 by Jeanne Sauron</p>
