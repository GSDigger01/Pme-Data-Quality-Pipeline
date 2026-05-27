-- models/analytics/dim_regions.sql
-- STAGING → ANALYTICS : dim_regions (incremental SCD1)
{{
  config(
    materialized = 'incremental',
    unique_key   = 'id_region'
  )
}}

SELECT
    id_region,
    nom_region,
    departements,
    ville_principale,
    zone_commerciale,
    {{ audit_columns() }}
FROM {{ ref('stg_regions') }}

{% if is_incremental() %}
    WHERE id_region NOT IN (SELECT id_region FROM {{ this }})
       OR nom_region != (
            SELECT nom_region FROM {{ this }} WHERE id_region = stg_regions.id_region
       )
{% endif %}
