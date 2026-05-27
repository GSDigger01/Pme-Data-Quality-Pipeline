-- models/staging/stg_vendeurs.sql
-- RAW → STAGING : dim_vendeurs
{{ config(materialized='table') }}

SELECT
    id_vendeur::INTEGER             AS id_vendeur,
    INITCAP(TRIM(prenom))           AS prenom,
    INITCAP(TRIM(nom))              AS nom,
    LOWER(TRIM(email_vendeur))      AS email_vendeur,
    TRIM(equipe)                    AS equipe,
    NULLIF(TRIM(manager), '')       AS manager,   -- NULL conservé si manager non assigné
    {{ audit_columns() }}
FROM {{ source('raw', 'dim_vendeurs') }}
WHERE NULLIF(TRIM(id_vendeur), '') IS NOT NULL
