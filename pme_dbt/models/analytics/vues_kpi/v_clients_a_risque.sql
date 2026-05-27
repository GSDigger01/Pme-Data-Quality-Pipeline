-- Vue : clients inactifs depuis plus de 90 jours (base pour Reverse ETL CRM)
{{ config(materialized='view') }}
SELECT
    c.id_client,
    c.raison_sociale,
    c.segment,
    r.nom_region,
    MAX(fv.date_commande)           AS derniere_commande,
    COUNT(fv.id_vente)              AS nb_commandes_total,
    ROUND(SUM(fv.montant_ht), 2)    AS ca_ht_total,
    CURRENT_DATE - MAX(fv.date_commande) AS jours_inactif
FROM {{ ref('dim_clients') }} c
LEFT JOIN {{ ref('fait_ventes') }} fv  ON c.id_client = fv.id_client
LEFT JOIN {{ ref('dim_regions') }} r   ON c.id_region = r.id_region
GROUP BY c.id_client, c.raison_sociale, c.segment, r.nom_region
HAVING MAX(fv.date_commande) < CURRENT_DATE - INTERVAL '90 days'
    OR MAX(fv.date_commande) IS NULL
ORDER BY jours_inactif DESC NULLS FIRST
