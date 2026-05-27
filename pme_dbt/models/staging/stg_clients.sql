-- models/staging/stg_clients.sql
-- RAW → STAGING : dim_clients
-- Corrections : dedup, email/tel regex, INITCAP, NULL sur champs obligatoires
{{ config(materialized='table') }}

WITH dedup AS (
    -- DISTINCT ON : garde la première ligne par raison_sociale (plus petit id)
    SELECT DISTINCT ON (LOWER(TRIM(raison_sociale))) *
    FROM {{ source('raw', 'dim_clients') }}
    WHERE NULLIF(TRIM(raison_sociale), '') IS NOT NULL
    ORDER BY LOWER(TRIM(raison_sociale)), id_client::INTEGER ASC
)
SELECT
    id_client::INTEGER                      AS id_client,
    INITCAP(TRIM(raison_sociale))           AS raison_sociale,

    -- Email invalide → NULL (détecté par les tests dbt-expectations)
    CASE
        WHEN TRIM(email) ~ '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$'
        THEN LOWER(TRIM(email))
        ELSE NULL
    END                                     AS email,

    -- Téléphone invalide → NULL
    CASE
        WHEN TRIM(telephone) ~ '^\+33 0[67] ([0-9]{2} ){3}[0-9]{2}$'
        THEN TRIM(telephone)
        ELSE NULL
    END                                     AS telephone,

    UPPER(TRIM(segment))                    AS segment,
    id_region::INTEGER                      AS id_region,
    {{ audit_columns() }}
FROM dedup
