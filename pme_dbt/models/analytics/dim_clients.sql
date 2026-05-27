-- models/analytics/dim_clients.sql
-- STAGING → ANALYTICS : dim_clients (incremental SCD1)
{{
  config(
    materialized = 'incremental',
    unique_key   = 'id_client'
  )
}}

SELECT
    id_client,
    raison_sociale,
    email,
    telephone,
    segment,
    id_region,
    {{ audit_columns() }}
FROM {{ ref('stg_clients') }}
WHERE raison_sociale IS NOT NULL

{% if is_incremental() %}
    AND (
        id_client NOT IN (SELECT id_client FROM {{ this }})
        OR segment != (SELECT segment FROM {{ this }} WHERE id_client = stg_clients.id_client)
        OR raison_sociale != (SELECT raison_sociale FROM {{ this }} WHERE id_client = stg_clients.id_client)
    )
{% endif %}
