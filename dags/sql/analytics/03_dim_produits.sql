-- =============================================================================
-- sql/analytics/03_dim_produits.sql
-- STAGING → ANALYTICS : dim_produits
-- =============================================================================

DROP TABLE IF EXISTS analytics.dim_produits CASCADE;

CREATE TABLE analytics.dim_produits (
    sk_produit      SERIAL PRIMARY KEY,
    id_produit      INTEGER        NOT NULL,
    libelle         TEXT           NOT NULL,
    categorie       TEXT,
    sous_categorie  TEXT,
    prix_catalogue  NUMERIC(10, 2),
    unite           TEXT
);

INSERT INTO analytics.dim_produits
    (id_produit, libelle, categorie, sous_categorie, prix_catalogue, unite)
SELECT
    id_produit,
    libelle,
    categorie,
    sous_categorie,
    prix_catalogue,
    unite
FROM staging.dim_produits
WHERE libelle IS NOT NULL;
