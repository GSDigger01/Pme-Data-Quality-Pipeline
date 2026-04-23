-- =============================================================================
-- sql/analytics/04_dim_vendeurs.sql
-- STAGING → ANALYTICS : dim_vendeurs
--
-- nom_complet : colonne GENERATED ALWAYS AS STORED
-- PostgreSQL la calcule à l'INSERT et la stocke physiquement.
-- L'outil BI la lit comme une colonne normale — zéro calcul à la volée.
-- =============================================================================

DROP TABLE IF EXISTS analytics.dim_vendeurs CASCADE;

CREATE TABLE analytics.dim_vendeurs (
    sk_vendeur      SERIAL PRIMARY KEY,
    id_vendeur      INTEGER NOT NULL,
    prenom          TEXT,
    nom             TEXT,
    nom_complet     TEXT GENERATED ALWAYS AS (prenom || ' ' || nom) STORED,
    email_vendeur   TEXT,
    equipe          TEXT,
    manager         TEXT
);

INSERT INTO analytics.dim_vendeurs
    (id_vendeur, prenom, nom, email_vendeur, equipe, manager)
SELECT
    id_vendeur,
    prenom,
    nom,
    email_vendeur,
    equipe,
    manager
FROM staging.dim_vendeurs;
