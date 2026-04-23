-- =============================================================================
-- sql/analytics/01_dim_regions.sql
-- STAGING → ANALYTICS : dim_regions
--
-- Surrogate key (sk_region) ajoutée.
-- Bonne pratique datawarehouse : la PK de la dim ne dépend jamais
-- de l'ID source — qui peut changer, être recyclé ou fusionner.
-- =============================================================================

DROP TABLE IF EXISTS analytics.dim_regions CASCADE;

CREATE TABLE analytics.dim_regions (
    sk_region        SERIAL PRIMARY KEY,
    id_region        INTEGER NOT NULL,
    nom_region       TEXT    NOT NULL,
    departements     TEXT,
    ville_principale TEXT,
    zone_commerciale TEXT
);

INSERT INTO analytics.dim_regions
    (id_region, nom_region, departements, ville_principale, zone_commerciale)
SELECT
    id_region,
    nom_region,
    departements,
    ville_principale,
    zone_commerciale
FROM staging.dim_regions;
