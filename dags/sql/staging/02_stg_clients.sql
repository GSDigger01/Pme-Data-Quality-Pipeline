-- =============================================================================
-- sql/staging/02_stg_clients.sql
-- RAW → STAGING : dim_clients
--
-- Erreurs corrigées ici :
--   1. Dédoublonnage sur raison_sociale (garde le plus petit id)
--   2. Email invalide  → NULL  (regex RFC-5322 simplifiée)
--   3. Téléphone invalide → NULL  (format +33 0X XX XX XX)
--   4. raison_sociale vide → ligne exclue (champ obligatoire)
--   5. INITCAP sur raison_sociale, UPPER sur segment
-- =============================================================================

DROP TABLE IF EXISTS staging.dim_clients;

CREATE TABLE staging.dim_clients AS
SELECT
    id_client::INTEGER                      AS id_client,
    INITCAP(TRIM(raison_sociale))           AS raison_sociale,

    -- Validation email : NULL si format invalide
    -- GX niveau 1 détectera les NULLs restants sur ce champ
    CASE
        WHEN TRIM(email) ~ '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$'
        THEN LOWER(TRIM(email))
        ELSE NULL
    END                                     AS email,

    -- Validation téléphone : format +33 0X XX XX XX
    CASE
        WHEN TRIM(telephone) ~ '^\+33 0[67] ([0-9]{2} ){3}[0-9]{2}$'
        THEN TRIM(telephone)
        ELSE NULL
    END                                     AS telephone,

    UPPER(TRIM(segment))                    AS segment,
    id_region::INTEGER                      AS id_region

FROM (
    -- DISTINCT ON : garde la première ligne par raison_sociale (le plus petit id)
    -- C'est la syntaxe PostgreSQL pour le dédoublonnage efficace
    SELECT DISTINCT ON (LOWER(TRIM(raison_sociale))) *
    FROM raw.dim_clients
    WHERE NULLIF(TRIM(raison_sociale), '') IS NOT NULL
    ORDER BY LOWER(TRIM(raison_sociale)), id_client::INTEGER ASC
) dedup;
