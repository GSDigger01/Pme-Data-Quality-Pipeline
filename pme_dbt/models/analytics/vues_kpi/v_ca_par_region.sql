-- Vue : CA par région
{{ config(materialized='view') }}
SELECT
    r.id_region,
    r.nom_region,
    r.zone_commerciale,
    COUNT(DISTINCT fv.id_client)    AS nb_clients_actifs,
    COUNT(fv.id_vente)              AS nb_commandes,
    ROUND(SUM(fv.montant_ht), 2)    AS ca_ht_total,
    ROUND(SUM(fv.montant_ttc), 2)   AS ca_ttc_total,
    ROUND(AVG(fv.montant_ht), 2)    AS panier_moyen_ht
FROM {{ ref('fait_ventes') }} fv
JOIN {{ ref('dim_regions') }} r ON fv.id_region = r.id_region
GROUP BY r.id_region, r.nom_region, r.zone_commerciale
ORDER BY ca_ht_total DESC
