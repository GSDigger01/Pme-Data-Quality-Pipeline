-- Vue : évolution du CA mensuel
{{ config(materialized='view') }}
SELECT
    annee_commande                  AS annee,
    mois_commande                   AS mois,
    trimestre,
    TO_CHAR(date_commande, 'YYYY-MM') AS mois_label,
    COUNT(id_vente)                 AS nb_commandes,
    COUNT(DISTINCT id_client)       AS nb_clients_distincts,
    ROUND(SUM(montant_ht), 2)       AS ca_ht,
    ROUND(SUM(montant_ttc), 2)      AS ca_ttc,
    ROUND(AVG(montant_ht), 2)       AS panier_moyen
FROM {{ ref('fait_ventes') }}
GROUP BY annee_commande, mois_commande, trimestre, TO_CHAR(date_commande, 'YYYY-MM')
ORDER BY annee, mois
