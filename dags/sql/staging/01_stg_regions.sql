-- =============================================================================
-- sql/staging/01_stg_regions.sql
-- RAW → STAGING : dim_regions
--
-- Responsabilité : cast des types + nettoyage des espaces.
-- Pas d'erreurs intentionnelles sur cette table — transformation minimale.
-- =============================================================================

DROP TABLE IF EXISTS staging.dim_regions;

CREATE TABLE staging.dim_regions AS
SELECT
    id_region::INTEGER          AS id_region,
    TRIM(nom_region)            AS nom_region,
    TRIM(departements)          AS departements,
    TRIM(ville_principale)      AS ville_principale,
    TRIM(zone_commerciale)      AS zone_commerciale

FROM raw.dim_regions
WHERE NULLIF(TRIM(id_region), '') IS NOT NULL;
