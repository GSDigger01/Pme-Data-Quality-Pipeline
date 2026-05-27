-- models/analytics/dim_vendeurs.sql
-- STAGING → ANALYTICS : dim_vendeurs (incremental SCD1)
{{
  config(
    materialized = 'incremental',
    unique_key   = 'id_vendeur'
  )
}}

SELECT
    id_vendeur,
    prenom,
    nom,
    prenom || ' ' || nom    AS nom_complet,
    email_vendeur,
    equipe,
    manager,
    {{ audit_columns() }}
FROM {{ ref('stg_vendeurs') }}

{% if is_incremental() %}
    WHERE id_vendeur NOT IN (SELECT id_vendeur FROM {{ this }})
       OR equipe != (SELECT equipe FROM {{ this }} WHERE id_vendeur = stg_vendeurs.id_vendeur)
{% endif %}
