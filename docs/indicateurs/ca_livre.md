# Fiche indicateur : CA livré

Exemple traité en cours. Les fiches du projet final suivent le même plan
(modèle : `_modele_fiche.md`).

## Définition

| | |
|---|---|
| Nom technique | `ca_livre` (métrique `revenue_delivered`) |
| Libellé | CA des commandes livrées (articles, hors port) |
| Question métier | Combien avons-nous réellement vendu chaque mois ? |
| Définition | Somme des prix des articles des commandes livrées au client, hors frais de port. |
| Formule | somme de `price` des articles, pour les commandes au statut `delivered` |
| Périmètre | Commandes au statut `delivered`, de septembre 2016 à août 2018 |
| Axe d'analyse | Mois d'achat (`purchased_at`), pas mois de livraison |
| Unité | BRL |
| Où vit la règle | Colonne `fct_orders.revenue_delivered`, et nulle part ailleurs |

## Généalogie

`dbt ls -s +exposure:tableau_ca_livre --resource-type source --resource-type model --resource-type metric --resource-type exposure` :

```
exposure:olist.tableau_ca_livre
metric:olist.revenue_delivered
olist.exports.export_ca_livre_mensuel
olist.marts.fct_orders
olist.intermediate.int_order_payments_pivoted
olist.intermediate.int_orders_enriched
olist.staging.olist.stg_olist__customers
olist.staging.olist.stg_olist__order_items
olist.staging.olist.stg_olist__order_payments
olist.staging.olist.stg_olist__orders
source:olist.olist.customers
source:olist.olist.order_items
source:olist.olist.order_payments
source:olist.olist.orders
```

dbt donne la généalogie au niveau des modèles : `fct_orders` dépend aussi des
paiements et des clients, que l'indicateur n'utilise pas. Au niveau des colonnes :

```
source olist.order_items.price  →  stg_olist__order_items.price  ─┐
                                                                  ├→  fct_orders.revenue_delivered
source olist.orders.order_status →  stg_olist__orders.order_status ┘        │
                                                         ┌──────────────────┼──────────────────┐
                                          SQL sur le mart    métrique revenue_delivered    export_ca_livre_mensuel
                                                                                                  │
                                                                                  exposure tableau_ca_livre
```

## Pièges des données et décisions prises

| Piège constaté | Ampleur sur les vraies données | Décision |
|---|---|---|
| Quatre définitions plausibles du CA | 13,59 / 15,84 / 16,01 / 13,22 M BRL | Articles hors port, commandes livrées : 13,22 M BRL |
| Fan-out si l'on joint articles et paiements avant d'agréger | +617 k BRL (+4,5 %) | `fct_orders` agrège chaque table au grain commande avant la jointure |
| Commandes sans article | 775, aucune livrée | Comptent pour 0 ; un test vérifie qu'aucune commande livrée n'est sans article |
| Commandes « delivered » sans date de livraison | 8 | Comptées : le statut fait foi |

## Tests qui protègent l'indicateur

| Test | Couche | Ce qu'il détecte |
|---|---|---|
| `assert_prix_positifs` | staging | un prix ou un port négatif |
| `assert_commandes_livrees_avec_articles` | mart | une commande livrée dont les articles ont disparu |
| `assert_reconciliation_ca_articles` | staging → marts | un montant d'articles qui change d'une couche à l'autre (fan-out, perte) |
| `assert_reconciliation_nb_commandes` | staging → mart | des commandes dupliquées ou perdues par une jointure |
| `accepted_values` sur `order_status` | staging | un statut inconnu, qui sortirait la commande du périmètre |
| `unique` sur `stg_olist__orders.order_id` | staging | une commande chargée deux fois |
| `not_null` sur `revenue_delivered` | mart | une règle qui renverrait un vide |

## Points de consommation

| Point | Comment le lire | Novembre 2017 |
|---|---|---|
| SQL sur le mart | requête dans `indicateurs/ca_livre.yml` | 987 765,37 |
| Couche sémantique | `mf query --metrics revenue_delivered --group-by metric_time__month` | 987 765,37 |
| Export / tableau de bord | `exports/ca_livre_mensuel.csv` | 987 765,37 |

Total sur la période : 13 221 498,11 BRL.

Résultat de `python scripts/verifier_coherence.py --indicateur ca_livre` :

```
== ca_livre ==
  sql          25 lignes
  métrique     25 lignes
  csv          25 lignes
  COHÉRENT : 25 lignes identiques aux trois points.
```
