-- models/analytics/fait_ventes.sql
-- STAGING → ANALYTICS : fait_ventes (incremental append-only)
-- Le fait est immuable : une vente ne se modifie jamais.
-- ON CONFLICT (id_vente) DO NOTHING → évite les doublons sans SCD
{{
  config(
    materialized     = 'incremental',
    unique_key       = 'id_vente',
    incremental_strategy = 'merge',
    merge_update_columns = []   -- liste vide = INSERT uniquement, jamais UPDATE
  )
}}

SELECT
    fv.id_vente,
    fv.date_commande,
    EXTRACT(YEAR    FROM fv.date_commande)::INTEGER  AS annee_commande,
    EXTRACT(QUARTER FROM fv.date_commande)::INTEGER  AS trimestre,
    EXTRACT(MONTH   FROM fv.date_commande)::INTEGER  AS mois_commande,
    fv.id_client,
    fv.id_produit,
    fv.id_vendeur,
    fv.id_region,
    fv.quantite,
    fv.prix_unitaire,
    fv.remise_pct,
    fv.montant_ht,
    ROUND(fv.montant_ht * 1.20, 2)                  AS montant_ttc,
    {{ audit_columns() }}
FROM {{ ref('stg_fait_ventes') }} fv
INNER JOIN {{ ref('dim_clients') }}  dc ON fv.id_client = dc.id_client
LEFT  JOIN {{ ref('dim_produits') }} dp ON fv.id_produit = dp.id_produit

{% if is_incremental() %}
    WHERE fv.id_vente NOT IN (SELECT id_vente FROM {{ this }})
{% endif %}
