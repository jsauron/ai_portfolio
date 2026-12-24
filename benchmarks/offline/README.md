# RAG B2B · À quel moment introduire les critères de décision ?

Dans le [comparateur e-commerce B2B](../../README.md#cadrage-b2b), les cinq critères servent à calculer le classement des plateformes. Faut-il aussi les répéter dans chaque requête de recherche documentaire ? Ce test isole cette étape du mode RAG, en amont des notes et de la recommandation.

La fiche « stock » mentionne le connecteur ERP. Dans [q02](questions.csv), on cherche les tarifs négociés par client. La requête standard ajoute les critères génériques d’intégration ERP et place la fiche « stock » devant la grille contractuelle. Sans cette liste, la grille arrive en tête.

## Protocole

Le jeu comprend [18 fiches fictives](documents.csv) et [36 questions annotées](questions.csv). Une ou deux fiches sont attendues par question. Les 18 premières visent un seul sujet, les 13 suivantes en combinent deux et les cinq dernières utilisent des formulations indirectes. Aucun historique client ni donnée de compte.

1. Ajuster un vocabulaire TF-IDF sur les fiches seules. Les vecteurs sont complétés par des zéros jusqu’à 1 536 dimensions. Une requête sans terme commun utilise une dimension réservée, orthogonale à toutes les fiches.
2. Injecter cet encodeur local dans le [service Rails](../../app/services/cadrage_benchmark/retrieval_service.rb) à la place du client d’embeddings distant. Les deux variantes appellent le même service et pgvector. La seconde remplace uniquement la liste des critères par un tiret. Les autres champs de contexte gardent leur valeur par défaut.
3. Comparer les trois premiers résultats après application du seuil de distance cosinus de 0,8. Les tables PostgreSQL temporaires contiennent une fiche par extrait, sans index approximatif. Les écritures sont annulées en fin d’expérience.
4. Reprendre le premier extrait intégral comme réponse de référence ou s’abstenir en l’absence d’extrait. WebMock interdit les appels HTTP pendant le test.

## Résultats

Sur les 36 questions, le premier extrait répond à tout ou partie de la demande dans **12 cas avec les critères** et **28 cas sans les critères**. Ce résultat porte sur la recherche lexicale locale. Il reste à vérifier avec les embeddings utilisés par le [mode documentaire](../../app/services/cadrage_benchmark/rag_orchestrator_service.rb).

[Résultats par question et environnement](results.json) · Ruby 3.3.5, Rails 8.1.4.1, PostgreSQL 18.4 et pgvector 0.8.2 sur Mac. La CI réexécute les deux variantes avec Ruby 3.3.14.

| Mesure | Liste de critères incluse | Liste retirée |
|---|---:|---:|
| Rappel@3 | 44,44 % | 66,67 % |
| Précision@3 | 16,67 % | 27,78 % |
| MRR@3 | 0,4167 | 0,7917 |
| Premier extrait pertinent | 12/36 | 28/36 |
| Extrait recopié à l’identique | 36/36 | 36/36 |
| Citation conforme à la fiche indiquée | 36/36 | 36/36 |
| Temps p50 / p95 | 3,955 / 12,639 ms | 3,637 / 4,978 ms |
| Tokens distants / coût API par requête | 0 / 0 USD | 0 / 0 USD |

**Lecture.** Le rappel mesure la fraction des fiches attendues retrouvées. La précision divise le nombre de bonnes fiches par trois, même si le seuil laisse moins de trois résultats. Avec 49 fiches attendues sur les 108 positions possibles, son plafond est de 45,37 %. Le MRR est la moyenne des inverses du rang du premier document pertinent, avec zéro en l’absence de résultat pertinent parmi les trois premiers.

Le chronomètre couvre l’encodage de la requête, la recherche et l’extraction, après une requête de chauffe. Les percentiles utilisent le rang supérieur sur 36 mesures par variante. Les deux séries se succèdent dans le même processus. Les caches, l’ordre et le petit échantillon limitent toute conclusion sur la vitesse. Le coût machine est exclu.

**Limites.** La pertinence du premier passage sert d’indicateur de pertinence de la réponse extractive. Une fiche peut satisfaire une seule partie d’une question. La copie exacte et la vérification de la citation contrôlent la traçabilité mécanique. La fidélité d’une synthèse générée, sa pertinence pour un lecteur et le coût et la latence d’un LLM restent à mesurer. Le test lexical est sensible aux mots répétés. Les résultats ne suffisent pas pour changer le moteur de production.

## Reproduire

Dans un clone de développement avec Ruby, les gems du projet, PostgreSQL et pgvector, utiliser exclusivement une base de test dédiée avec le schéma public Rails. La préparation initiale de cette base peut réinitialiser son contenu.

```sh
bundle install
RAILS_ENV=test bin/rails db:prepare
bin/rails test test/benchmarks/offline_rag_test.rb
RAILS_ENV=test bin/rails runner benchmarks/offline/run.rb > tmp/rag-offline.json
```

Le fichier produit inclut le détail des métriques de chaque cas. Le [relevé versionné](results.json) conserve les rangs, les temps et les agrégats. Les [tests](../../test/benchmarks/offline_rag_test.rb) vérifient aussi une source hors sujet, une fausse attribution, une réponse inventée et une abstention.
