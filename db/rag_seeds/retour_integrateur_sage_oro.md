---
title: "REX intégrateur — migration Magento 1 vers OroCommerce avec Sage X3"
source_type: integrator_feedback
solution_name: "OroCommerce"
---

## Contexte client

Nous avons accompagné un distributeur B2B européen, ~120 M€ de CA, fortement dépendant d’un **Magento 1** en fin de vie. L’**ERP** de référence est **Sage X3** ; le **PIM** **Akeneo** était déjà en place mais sous-utilisé faute de **sync** fiable avec le front historique. L’objectif était double : sécuriser la plateforme e-commerce et moderniser les parcours **B2B** (**multi-account**, **devis**, listes autorisées). Le sponsor voulait un **déploiement** en dix-huit mois avec une phase Big Bang sur trois pays. Le **budget** intégration était serré mais réaliste sur le **middleware** et la TMA.

## Choix d’OroCommerce

OroCommerce a été retenu pour la **maturité B2B native** et la capacité à mapper les organisations clientes comme dans **Sage X3** (filiales, sites de livraison). Les ateliers **RFQ** ont montré que Shopify Plus ou BigCommerce aurait nécessité trop d’apps pour couvrir les mêmes **workflows** sans dette fonctionnelle évidente. **Adobe Commerce** était écarté pour un **TCO** **licence** jugé excessif par rapport au périmètre. Le **time-to-market** d’Oro a été accepté plus long à condition d’une **API** propre vers **Sage**.

## Intégration Sage X3 et middleware

L’**intégration ERP** s’est faite via un **middleware** événementiel (files RabbitMQ) avec mapping IDoc-like vers les webhooks Oro. Les **connecteur** existants du marché ne couvraient pas toutes les règles de **prix** (grilles par contrat-cadre + remises ponctuelles). Nous avons donc codé des adaptateurs spécifiques : **sync** clients, tarifs, stocks multi-dépôts, statuts commande. La **sync** catalogue depuis **Akeneo** a été stabilisée en passant par le même bus : les **attributs produit** techniques sont aujourd’hui la **source de vérité** unique. Les premiers mois ont été **difficiles** : timeouts **Sage** et messages dupliqués ont généré des incidents **négatifs** visibles par les vendeurs terrain.

## Migration Magento 1 et données

La migration **Magento 1** a porté sur comptes, adresses, historiques de commandes récents et contenus CMS. Les **rôles acheteur** ont été reconfigurés manuellement pour éviter d’importer des droits incohérents. Nous avons évité de répliquer certaines extensions M1 obsolètes : refonte des règles promo côté Oro. Le **déploiement** a utilisé des bascules par pays avec feature flags sur les **prix** et les méthodes de paiement **B2B**. La **performance** a été validée sous charge avec tests Gatling sur le tunnel **quote** → commande.

## Délais, difficultés et résultats

Le planning initial de dix-huit mois a glissé de quatre mois, principalement à cause de la **complexité** des règles **Sage** et de la reprise de dette **PIM**. Les métiers ont jugé **positive** la stabilité du noyau **B2B** après la mise en prod : moins d’appels support sur les erreurs de **prix**. Les équipes IT soulignent la **flexibilité** Symfony pour corriger rapidement les bugs **API**. Le **TCO** réel a dépassé de 12 % le budget à cause de heures **middleware** non anticipées sur les cas **EDI** fournisseurs. Malgré cela, le comité de direction valide le **ROI** via la baisse des commandes erronées et le gain **agilité** sur les **workflows** **corporate**.

## Points de vigilance pour un prochain projet

Nous recommandons de cadrer très tôt les limites de **sync** temps réel vs batch nocturne avec **Sage X3**, et de budgétiser un runbook incidents **API** dès le jour J. Un **PIM** sans gouvernance tue la **performance** du storefront même avec une bonne plateforme. Enfin, prévoir de la marge **TMA** sur les évolutions **RFQ** : les métiers découvrent souvent des cas limites après la première vague de **déploiement**. Oro reste, selon nous, un choix **cohérent** pour ce profil **ERP** + **B2B** exigeant.

## Leçons sur le change management

Le **change management** a été sous-investi au début : les acheteurs **corporate** ont résisté au nouveau portail **self-service**. Des ateliers ciblés et des tutoriels sur les **devis** en ligne ont inversé la tendance. Côté technique, la documentation **API** partagée avec l’équipe **ERP** a réduit les frictions. Globalement, le bilan est **positif** avec des réserves honnêtes sur la **courbe** d’apprentissage **Symfony** pour les équipes internes habituées à Magento.

## Suivi post go-live

Après six mois de production, nous monitorons toujours la latence **middleware** et les files mortes. Les évolutions **Akeneo** (nouveaux attributs réglementaires) passent désormais en CI avec tests de non-régression sur les fiches **B2B**. Le client envisage un deuxième **déploiement** pays en réutilisant 70 % des développements, ce qui valide l’approche **API-first** choisie avec Oro.

## Annexes techniques (extraits)

Les **connecteur** **Sage** ont été instrumentés avec des métriques Prometheus : taux de succès, durée moyenne, messages en erreur par type de document. Les alertes Slack préviennent l’équipe **ERP** lorsque la **sync** stocks dépasse cinq minutes de retard, ce qui évite les ventes sur stock fantôme. Ce dispositif a été perçu comme un **gain** majeur par rapport à l’ancien **Magento 1**, où les incidents n’étaient détectés qu’au téléphone des commerciaux. La **roadmap** prévoit d’étendre le même niveau d’**observabilité** aux flux **EDI** entrants.
