# Fiche indicateur : <libellé>

> Copiez ce fichier en `docs/indicateurs/<nom_technique>.md` et remplacez
> chaque `<...>`. Une fiche se lit sans ouvrir le code.

## Définition

| | |
|---|---|
| Nom technique | `<nom_technique>` |
| Libellé | <libellé affiché dans le tableau de bord> |
| Question métier | <à quelle question répond-il ?> |
| Définition | <une phrase, sans jargon> |
| Formule | <ex. somme des prix des articles / nombre de commandes livrées> |
| Périmètre | <quelles commandes, quels statuts, quelle période> |
| Axe d'analyse | <mois d'achat, état du client...> |
| Unité | <BRL, %, jours, nombre> |
| Où vit la règle | <la colonne ou la mesure qui porte la règle, à un seul endroit> |

## Généalogie

De la source brute au chiffre affiché. Coller la sortie de
`dbt ls -s +exposure:<nom_exposure>` puis la résumer :

```
source olist.<table>  →  stg_olist__<...>  →  int_<...>  →  fct_<...>.<colonne>
                                                           →  métrique <...>
                                                           →  export <...>  →  exposure <...>
```

## Pièges des données et décisions prises

| Piège constaté | Ampleur sur les vraies données | Décision |
|---|---|---|
| <ex. commandes livrées sans date> | <8 commandes> | <exclues du calcul, documenté> |

## Tests qui protègent l'indicateur

Seuls les tests en erreur comptent : un `warn` n'arrête pas une mise en production.

| Test | Couche | Ce qu'il détecte |
|---|---|---|
| <nom du test> | <staging / intermediate / mart> | <l'incohérence qu'il attrape> |

## Points de consommation

| Point | Comment le lire | Valeur de contrôle |
|---|---|---|
| SQL sur le mart | requête dans `indicateurs/<nom>.yml` | <valeur pour un mois donné> |
| Couche sémantique | `mf query --metrics <...> --group-by <...>` | <même valeur> |
| Export / tableau de bord | `exports/<...>.csv` | <même valeur> |

Résultat de `python scripts/verifier_coherence.py --indicateur <nom>` :

```
<coller la sortie>
```
