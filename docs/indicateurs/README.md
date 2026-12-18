# Projet final : un indicateur, de la source au chiffre

Travail **individuel**. Chacun reçoit un indicateur de la liste ci-dessous et le
mène de bout en bout dans son dépôt. La correction se fait sur le dépôt rendu,
sans soutenance : tout ce qui n'est pas dans le dépôt n'existe pas.

## Ce que doit contenir le dépôt

1. **Une seule définition.** La règle de calcul vit à un seul endroit : une
   colonne documentée d'un mart (ou une mesure), exposée par une métrique dans
   `models/marts/_semantic.yml`. Aucun point de consommation ne la réécrit.
2. **Trois points de consommation**, déclarés dans `indicateurs/<nom>.yml`
   (modèle : `indicateurs/_modele.yml`) : une requête SQL sur le mart, la
   métrique lue avec `mf query`, un export CSV produit par un modèle de
   `models/exports/`.
3. **Une exposure** qui dépend de l'export et de la métrique.
4. **Une fiche** `docs/indicateurs/<nom>.md` (modèle : `_modele_fiche.md`).
5. **Des tests en erreur** qui protègent l'indicateur, recensés dans la fiche.

## Avant de rendre

```bash
dbt build                                  # doit passer sur les données propres
python scripts/verifier_detection.py       # vos tests attrapent-ils p1, p2, p3 ?
python scripts/verifier_coherence.py       # même valeur aux trois points ?
dbt ls -s +exposure:<nom_exposure>         # la généalogie de la fiche
```

Rendu : un tag Git `rendu` sur le dernier commit, poussé avant la date annoncée.

```bash
git tag rendu && git push origin rendu
```

## Les indicateurs

Axe d'analyse : le mois d'achat (`metric_time__month`), sauf mention contraire.
La colonne « Piste » signale un piège connu ; il y en a d'autres.

| Nom technique | Définition | Piste |
|---|---|---|
| `panier_moyen` | Montant payé moyen par commande livrée | une commande peut avoir plusieurs paiements |
| `taux_retard` | Part des commandes livrées après le jour promis | dates ou horodatages ? |
| `delai_livraison_moyen` | Délai moyen entre achat et livraison, en jours, commandes livrées | des commandes « delivered » sans date de livraison |
| `note_moyenne_avis` | Note moyenne des avis clients (1 à 5) | `review_id` n'est pas unique |
| `clients_actifs` | Nombre de clients distincts ayant commandé dans le mois | `customer_id` change à chaque commande |
| `ca_par_categorie` | CA des articles livrés, par mois et par catégorie (en anglais) | produits sans catégorie, catégories non traduites |
| `taux_annulation` | Part des commandes annulées ou indisponibles | quels statuts comptent ? à justifier |
| `part_fret` | Frais de port / (articles + port), commandes livrées | le fret est porté par l'article |
| `ca_moyen_vendeur` | CA livré / nombre de vendeurs ayant vendu dans le mois | une commande peut avoir plusieurs vendeurs |

Si deux personnes reçoivent le même indicateur, la seconde l'analyse par état du
client (`customer_state`) au lieu du mois.

L'indicateur `ca_livre` (CA des commandes livrées) est l'exemple traité en cours :
il n'est pas attribué.
