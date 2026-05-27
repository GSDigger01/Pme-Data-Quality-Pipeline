-- Vue : CA par vendeur
{{ config(materialized='view') }}
SELECT
    v.id_vendeur,
    v.nom_complet,
    v.equipe,
    COUNT(fv.id_vente)              AS nb_commandes,
    SUM(fv.quantite)                AS nb_articles,
    ROUND(SUM(fv.montant_ht), 2)    AS ca_ht_total,
    ROUND(AVG(fv.montant_ht), 2)    AS panier_moyen_ht,
    ROUND(AVG(fv.remise_pct), 1)    AS remise_moyenne_pct
FROM {{ ref('fait_ventes') }} fv
JOIN {{ ref('dim_vendeurs') }} v ON fv.id_vendeur = v.id_vendeur
GROUP BY v.id_vendeur, v.nom_complet, v.equipe
ORDER BY ca_ht_total DESC
