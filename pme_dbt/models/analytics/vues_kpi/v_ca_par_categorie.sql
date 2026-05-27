-- Vue : Pareto CA par catégorie produit
{{ config(materialized='view') }}
SELECT
    p.categorie,
    p.sous_categorie,
    COUNT(DISTINCT fv.id_produit)   AS nb_produits,
    COUNT(fv.id_vente)              AS nb_commandes,
    SUM(fv.quantite)                AS nb_articles,
    ROUND(SUM(fv.montant_ht), 2)    AS ca_ht_total,
    ROUND(AVG(fv.remise_pct), 1)    AS remise_moyenne_pct,
    ROUND(
        SUM(fv.montant_ht) * 100.0 / SUM(SUM(fv.montant_ht)) OVER (), 1
    )                               AS part_ca_pct
FROM {{ ref('fait_ventes') }} fv
JOIN {{ ref('dim_produits') }} p ON fv.id_produit = p.id_produit
GROUP BY p.categorie, p.sous_categorie
ORDER BY ca_ht_total DESC
