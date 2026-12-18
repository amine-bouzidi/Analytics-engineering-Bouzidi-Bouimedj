# TP 1 · Modèle en étoile d'Olist

Binôme : Bouzidi Amine / Bouimedj Wafi

Consignes : `docs/tp1_consignes.md`. Vos requêtes vont dans `docs/tp1_requetes.sql`.

## 1. Inventaire des tables brutes

| Table | Lignes | Clé candidate | Unique ? |
|---|---|---|---|
| orders | 99 441 | order_id | Oui |
| customers | 99 441 | customer_id | Oui (mais ne désigne pas une personne : voir section 2) |
| order_items | 112 650 | order_id + order_item_id | Oui (clé composée) |
| order_payments | 103 886 | order_id + payment_sequential | Oui (clé composée) |
| order_reviews | 99 224 | review_id + order_id | Oui (review_id seul : non, 98 410 valeurs distinctes) |
| products | 32 951 | product_id | Oui |
| sellers | 3 095 | seller_id | Oui |
| category_translation | 71 | product_category_name | Oui |
| geolocation | 1 000 163 | aucune | Non : 19 015 codes postaux, et même zip + lat + lng ne donne que 720 154 combinaisons (lignes identiques) |

## 2. Pièges vérifiés

| Piège | Résultat de la requête | Conséquence pour le modèle |
|---|---|---|
| review_id n'est pas unique | 99 224 avis pour 98 410 review_id distincts (814 en trop) ; review_id + order_id est unique | La clé d'un avis est review_id + order_id. Un test d'unicité sur review_id seul échouerait |
| Catégories vides ou absentes de la traduction | À compléter avec ta requête (cours : 610 produits sans catégorie, 2 catégories non traduites) | Joindre category_translation en left join et gérer les valeurs vides (« inconnue »), sinon le CA par catégorie perd des lignes |
| Dates de livraison vides selon le statut | 2 963 commandes non livrées, toutes sans date de livraison sauf 6 annulées ; 8 commandes « delivered » sans date | Pour le délai : filtrer sur delivered ET date de livraison non nulle. Le statut seul ne suffit pas |

## 3. Des questions métier au grain

| Question | Mesure | Grain du fait : 1 ligne = | Dimensions |
|---|---|---|---|
| Chiffre d'affaires par catégorie et par mois | price (prix de l'article) | 1 article commandé (order_id + order_item_id) | dim_products (catégorie), dim_dates (mois) |
| Délai de livraison par État | delivery_days (livraison − achat) | 1 commande (order_id) | dim_customers (État), dim_dates (date d'achat) |
| Note moyenne par vendeur | review_score | 1 avis pour 1 vendeur de la commande (review_id + order_id + seller_id) | dim_sellers, dim_dates (date de l'avis) |

## 4. Tables de faits et dimensions

| Table | Type (fait / dimension) | Grain : 1 ligne = | Clé |
|---|---|---|---|
| dim_sellers | dimension | 1 vendeur | seller_id |
| dim_products | dimension | 1 produit (avec sa catégorie traduite) | product_id |
| dim_customers | dimension | 1 client unique | customer_unique_id |
| dim_dates | dimension | 1 jour | date_day |
| fct_order_items | fait | 1 article commandé | order_id + order_item_id |
| fct_orders | fait | 1 commande | order_id |
| fct_reviews | fait | 1 avis pour 1 vendeur de la commande | review_id + order_id + seller_id |

Tables brutes non retenues comme tables du modèle : order_payments (aucune des trois questions n'en a besoin), geolocation (optionnelle : ajouterait lat/lng à dim_sellers ou dim_customers), category_translation (absorbée dans dim_products).

## 5. Choix de modélisation

- **Grain « article » pour le CA** : une commande peut contenir des produits de catégories différentes ; au grain de la commande, la catégorie n'a pas de sens. On choisit le grain le plus fin utile (l'article), puis on agrège par catégorie et par mois.
- **Un fait par grain** : le prix existe par article, les dates de livraison une fois par commande, la note une fois par avis. Les mettre dans une même table dupliquerait les mesures (fan-out) et fausserait les moyennes.
- **Délai de livraison au grain commande** : au grain article, le délai d'une commande de 3 articles serait compté 3 fois dans la moyenne.
- **Note par vendeur** : la note appartient à la commande, le vendeur à l'article. On crée fct_reviews avec une ligne par avis et par vendeur de la commande : chaque vendeur reçoit la note de la commande. Limite : on ne peut pas sommer ou moyenner fct_reviews tous vendeurs confondus sans compter une même note plusieurs fois.
- **Client = customer_unique_id** : customer_id change à chaque commande, il ne sert pas à compter les clients. dim_customers est au grain du client unique ; si un client apparaît dans plusieurs États (à vérifier avec la requête V4), il faut décider quel État retenir.
- **Paiements écartés** : leur grain (1 paiement) multiplierait les lignes si on les joignait aux articles, et aucune des trois questions n'en a besoin.
- **Dates en dimension** : une seule dim_dates partagée par les trois faits, dessinée une seule fois.

## 6. Schéma

![Schéma en étoile](tp1_schema.png)
