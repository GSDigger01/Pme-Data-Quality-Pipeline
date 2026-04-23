-- =============================================================================
-- init.sql — Initialisation de la base de données
-- Exécuté automatiquement par Docker au premier démarrage du conteneur PostgreSQL
-- Suit le framework DAMA (Data Management Body of Knowledge)
-- =============================================================================

-- ─── Schémas ──────────────────────────────────────────────────────────────────

CREATE SCHEMA IF NOT EXISTS raw;
COMMENT ON SCHEMA raw IS 'Données brutes ingérées sans transformation. Miroir exact des CSV sources.';

CREATE SCHEMA IF NOT EXISTS staging;
COMMENT ON SCHEMA staging IS 'Nettoyage, validation, typage correct. Données corrigées et conformes.';

CREATE SCHEMA IF NOT EXISTS analytics;
COMMENT ON SCHEMA analytics IS 'Tables de faits et dimensions validées. Prêtes pour la BI.';


-- CREATE ROLE bi_user WITH LOGIN PASSWORD 'readonly_pass';
-- GRANT USAGE ON SCHEMA analytics TO bi_user;
-- GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO bi_user;
