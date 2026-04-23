-- =============================================================================
-- sql/analytics/02_dim_clients.sql
-- STAGING → ANALYTICS : dim_clients
-- =============================================================================

DROP TABLE IF EXISTS analytics.dim_clients CASCADE;

CREATE TABLE analytics.dim_clients (
    sk_client       SERIAL PRIMARY KEY,
    id_client       INTEGER NOT NULL,
    raison_sociale  TEXT    NOT NULL,
    email           TEXT,
    telephone       TEXT,
    segment         TEXT,
    id_region       INTEGER
);

INSERT INTO analytics.dim_clients
    (id_client, raison_sociale, email, telephone, segment, id_region)
SELECT
    id_client,
    raison_sociale,
    email,
    telephone,
    segment,
    id_region
FROM staging.dim_clients
WHERE raison_sociale IS NOT NULL;
