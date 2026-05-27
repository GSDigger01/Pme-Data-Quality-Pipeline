-- models/analytics/dim_produits.sql
-- STAGING → ANALYTICS : dim_produits (incremental SCD1)
{{
  config(
    materialized = 'incremental',
    unique_key   = 'id_produit'
  )
}}

SELECT
    id_produit,
    libelle,
    categorie,
    sous_categorie,
    prix_catalogue,
    unite,
    {{ audit_columns() }}
FROM {{ ref('stg_produits') }}
WHERE libelle IS NOT NULL

{% if is_incremental() %}
    AND (
        id_produit NOT IN (SELECT id_produit FROM {{ this }})
        OR prix_catalogue IS DISTINCT FROM (
            SELECT prix_catalogue FROM {{ this }} WHERE id_produit = stg_produits.id_produit
        )
    )
{% endif %}
