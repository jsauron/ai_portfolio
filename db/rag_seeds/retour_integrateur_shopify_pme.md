---
title: "REX intégrateur — passage d’un custom legacy à Shopify Plus (PME textile B2B)"
source_type: integrator_feedback
solution_name: "Shopify Plus"
---

## Contexte et contraintes

Notre client est une PME textile **B2B** française (~35 M€), avec un site **custom** PHP vieillissant et une gestion **catalogue** sous Excel partagés. L’**ERP** est un **Sage** hébergé chez un infogéreur ; pas de **PIM** structuré au départ. La direction voulait un **déploiement** **rapide** pour saisir une fenêtre commerciale avec des lookbooks saisonniers et un portail **self-service** pour revendeurs. Le **budget** était modeste : peu de marge pour un **middleware** lourd ou une **licence** onéreuse. Le critère **time-to-market** a primé sur la profondeur **B2B** absolue.

## Pourquoi Shopify Plus

Shopify Plus a été choisi pour la **rapidité** de mise en ligne, les thèmes **SaaS** et l’**écosystème** d’apps couvrant **B2B** wholesale, listes de **prix** et règles de minimum de commande. **BigCommerce** était sur la short list mais l’équipe marketing préférait l’UX Shopify et les intégrations **no-code** connues. **OroCommerce** et **Adobe Commerce** ont été écartés pour **coût** projet et besoin limité de **workflows** **corporate** multi-niveaux. Nous avons accepté certaines **limitations** sur les **RFQ** avancés au profit d’un **TTM** de cinq mois.

## Intégration ERP et données

L’**intégration ERP** repose sur un connecteur **SaaS** standard + quelques scripts **API** pour pousser clients et grilles tarifaires. La **sync** stocks est quasi temps réel dans les heures ouvrées ; les commandes repartent par **API** vers **Sage**. Sans **PIM**, nous avons structuré un référentiel Google Sheets validé puis importé via CSV automatisé, en attendant une industrialisation **Akeneo** phase 2. Les **attributs produit** coloris/tailles ont posé problème au début : erreurs de **prix** sur certaines variantes, corrigées par des règles de contrôle en amont. Le **middleware** est léger mais documenté pour éviter les silos.

## Parcours B2B et apps

Les comptes **B2B** sont gérés via l’app wholesale retenue ; les **pricing tiers** reflètent les catégories revendeurs. Les **devis** simples passent par formulaires et e-mail structuré plutôt que par un moteur **RFQ** complet : choix assumé pour tenir le **délai**. Les **rôles acheteur** restent basiques (acheteur / admin compte). Pour cette PME, c’est suffisant ; pour une holding, ce serait **limite**. L’**agilité** marketing a été **excellente** : mise en ligne de campagnes et **multi-sites** linguistiques sans redéploiement **ERP**.

## Résultats et satisfaction

Le **déploiement** a tenu le planning : cinq mois jusqu’au go-live national. Les retours **positifs** des commerciaux portent sur la **rapidité** des commandes récurrentes et la clarté du catalogue. Les points **négatifs** concernent encore quelques irritants **wholesale** (pas de workflow validation interne client) et la dépendance à deux apps payantes. Le **TCO** reste inférieur à une refonte **Adobe** ou Oro, ce qui était l’objectif **budget**. La **performance** pages est bonne grâce au **SaaS** managé ; peu de charge sur l’**infrastructure** interne.

## Limites B2B avancé et phase 2

Les **limitations** apparaissent maintenant que le client grandit : demandes de **RFQ** multi-lignes avec pièces techniques, besoin de **PIM** et envie de **EDI** fournisseurs. La **roadmap** prévoit un **PIM** léger et l’évaluation d’un **middleware** plus riche sans quitter Shopify. Le **time-to-market** initial a été un vrai **avantage** ; la **flexibilité** future passera par plus d’**API** custom et une gouvernance données plus stricte.

## Conseils aux intégrateurs

Pour un profil PME **B2B** similaire, nous conseillons de ne pas sur-ingénier le premier release : livrer vite, mesurer l’usage réel des **workflows**, puis itérer. Budgétiser tôt la phase **PIM** si le **catalogue** dépasse quelques milliers de SKU. Sur Shopify Plus, surveiller le **pricing** cumulé des apps : il gonfle vite le **TCO**. Globalement, ce **REX** est **positif** sur le ratio valeur / **complexité**, avec une conscience claire des plafonds **B2B** avancés.

## Culture produit et formation

La **formation** des équipes internes s’est faite en sprints courts avec vidéos et sandbox. Les acheteurs **B2B** ont adopté le portail après une campagne d’accompagnement téléphonique. Côté **ERP**, la collaboration avec l’infogéreur **Sage** a été cruciale pour stabiliser les plages de **sync**. Nous notons une **amélioration** mesurable du taux de commandes autonomes vs passage par les commerciaux, ce qui était un KPI **business** initial.

## Synthèse pour cadrage

En synthèse, Shopify Plus a permis un **déploiement** **rapide** pour une PME textile **B2B** avec **ERP** **Sage** standard et besoins **wholesale** modérés. Les **coût** directs sont maîtrisés ; les **risque** futurs portent sur la montée en complexité **B2B** et l’absence de **PIM** structuré. Ce profil illustre bien le positionnement **SaaS** **agile** dans les matrices **comparatives** lorsque le **TTM** prime sur la profondeur **corporate**.

## Mesures chiffrées (indicatives)

Sur les trois premiers mois post go-live, la part des commandes passées en **self-service** sans intervention commerciale a grimpé d’environ 18 points. Le temps moyen de traitement d’une commande standard a baissé grâce à la **sync** **API** plus régulière qu’avec l’ancien custom. Ces indicateurs ont rassuré la direction sur le **ROI** malgré les **limitations** fonctionnelles assumées. La **TMA** reste modérée : la majorité des tickets concerne le paramétrage **prix** saisonnier plutôt que la **stabilité** de la plateforme **SaaS**.
