-- models/staging/stg_regions.sql
-- RAW → STAGING : dim_regions
-- Transformation minimale : cast types + trim espaces
{{ config(materialized='table') }}

SELECT
    id_region::INTEGER          AS id_region,
    TRIM(nom_region)            AS nom_region,
    TRIM(departements)          AS departements,
    TRIM(ville_principale)      AS ville_principale,
    TRIM(zone_commerciale)      AS zone_commerciale,
    {{ audit_columns() }}
FROM {{ source('raw', 'dim_regions') }}
WHERE NULLIF(TRIM(id_region), '') IS NOT NULL
