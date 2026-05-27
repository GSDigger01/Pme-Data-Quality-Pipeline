-- =============================================================================
-- init-db/init.sql
-- Exécuté automatiquement par Docker au premier démarrage PostgreSQL
-- Crée les 3 schémas DAMA : raw / staging / analytics
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS raw;
COMMENT ON SCHEMA raw IS 'Données brutes ingérées sans transformation. Miroir exact des CSV.';

CREATE SCHEMA IF NOT EXISTS staging;
COMMENT ON SCHEMA staging IS 'Données nettoyées et typées. Tests dbt critiques.';

CREATE SCHEMA IF NOT EXISTS analytics;
COMMENT ON SCHEMA analytics IS 'Tables de faits, dimensions SCD1 et vues KPI métier.';
