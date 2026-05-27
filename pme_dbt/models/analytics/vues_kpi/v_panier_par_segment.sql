-- Vue : panier moyen et comportement d'achat par segment client
{{ config(materialized='view') }}
SELECT
    c.segment,
    COUNT(DISTINCT fv.id_client)    AS nb_clients,
    COUNT(fv.id_vente)              AS nb_commandes,
    ROUND(SUM(fv.montant_ht), 2)    AS ca_ht_total,
    ROUND(AVG(fv.montant_ht), 2)    AS panier_moyen_ht,
    ROUND(AVG(fv.remise_pct), 1)    AS remise_moyenne_pct,
    ROUND(
        COUNT(fv.id_vente)::NUMERIC / NULLIF(COUNT(DISTINCT fv.id_client), 0), 1
    )                               AS frequence_achat_moy
FROM {{ ref('fait_ventes') }} fv
JOIN {{ ref('dim_clients') }} c ON fv.id_client = c.id_client
GROUP BY c.segment
ORDER BY ca_ht_total DESC
