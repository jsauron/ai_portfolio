---
title: "Saleor — plateforme headless B2B émergente"
source_type: vendor_doc
solution_name: "Saleor"
---

## Saleor Commerce — alternative headless open-source pour le B2B

Saleor est une plateforme e-commerce headless open-source basée sur Python et GraphQL. Développée depuis 2018, elle cible les entreprises qui veulent un contrôle total sur le frontend tout en bénéficiant d'un backend e-commerce robuste.

### Fonctionnalités B2B natives

En B2B, Saleor propose la gestion multi-comptes entreprise, les catalogues privés par organisation, et les niveaux de tarification par segment client. Les workflows de commande peuvent être personnalisés via des plugins Python. Cependant, les fonctionnalités RFQ (Request for Quote) et les workflows d'approbation multi-niveaux ne sont pas natifs et nécessitent un développement custom. La gestion des rôles acheteur est basique comparée à OroCommerce.

### Intégration ERP et middleware

L'intégration ERP est facilitée par l'architecture API-first GraphQL. Des connecteurs communautaires existent pour SAP et Microsoft Dynamics. Pour Sage X3, il faut développer un middleware custom via l'API GraphQL, ce qui est faisable mais représente un effort d'intégration non négligeable. La synchronisation des stocks et des prix est temps réel via webhooks.

### Écosystème PIM et catalogue

Le PIM n'est pas intégré nativement dans Saleor. Il faut connecter Akeneo ou Pimcore via l'API GraphQL. L'enrichissement produit se fait côté PIM, Saleor servant de canal de diffusion. Les attributs produit sont flexibles (metadata JSONB) mais la gouvernance catalogue repose sur le PIM externe.

### Time-to-market et agilité

Le time-to-market est rapide pour les équipes maîtrisant React/Next.js côté frontend. Le backend est prêt à l'emploi via Saleor Cloud (SaaS managé). En revanche, la courbe d'apprentissage est significative pour des équipes habituées à Magento ou Shopify. Le déploiement initial prend typiquement 3 à 5 mois pour un projet B2B complet.

### TCO et licensing

Saleor est open-source (licence BSD), donc zéro coût de licence. Le TCO réel inclut l'hébergement (Saleor Cloud à partir de 2000 euros par mois ou self-hosted), le développement frontend custom (budget significatif), et la maintenance des intégrations. Pour une PME, le coût total est souvent comparable à Shopify Plus. Pour un grand compte, il reste inférieur à Adobe Commerce grâce à l'absence de licence.

### Limites identifiées pour le B2B mature

Les principales limites sont l'absence de RFQ natif, un écosystème de plugins moins riche que Shopify ou Adobe, et une communauté B2B encore restreinte. La documentation B2B est en retard par rapport à la documentation B2C. Le support enterprise est disponible uniquement via Saleor Cloud (pas en self-hosted).