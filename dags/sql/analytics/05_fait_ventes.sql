-- =============================================================================
-- sql/analytics/05_fait_ventes.sql
-- STAGING → ANALYTICS : fait_ventes
--
-- Colonnes calculées GENERATED ALWAYS AS STORED (calculées à l'INSERT) :
--   - annee_commande  : pour filtres temporels dans le BI
--   - trimestre       : Q1/Q2/Q3/Q4
--   - mois_commande   : pour agrégations mensuelles
--   - montant_ttc     : montant_ht × 1.20 (TVA 20%)
--
-- Jointures : on utilise les natural keys (id_*) dans le fait.
-- Les surrogate keys (sk_*) sont pour les lookups depuis l'outil BI.
--
-- INNER JOIN dim_clients : une vente sans client connu est exclue.
-- LEFT JOIN  dim_produits : une vente peut avoir id_produit NULL (erreur conservée).
-- =============================================================================

DROP TABLE IF EXISTS analytics.fait_ventes CASCADE;

CREATE TABLE analytics.fait_ventes (
    sk_vente        SERIAL          PRIMARY KEY,
    id_vente        INTEGER         NOT NULL,
    date_commande   DATE            NOT NULL,
    annee_commande  INTEGER         GENERATED ALWAYS AS (EXTRACT(YEAR    FROM date_commande)::INTEGER) STORED,
    trimestre       TEXT            GENERATED ALWAYS AS ('Q' || EXTRACT(QUARTER FROM date_commande)::TEXT) STORED,
    mois_commande   INTEGER         GENERATED ALWAYS AS (EXTRACT(MONTH   FROM date_commande)::INTEGER) STORED,
    id_client       INTEGER,
    id_produit      INTEGER,
    id_vendeur      INTEGER,
    id_region       INTEGER,
    quantite        INTEGER         NOT NULL,
    prix_unitaire   NUMERIC(10, 2),
    remise_pct      NUMERIC(5, 1)   DEFAULT 0,
    montant_ht      NUMERIC(10, 2)  NOT NULL,
    montant_ttc     NUMERIC(10, 2)  GENERATED ALWAYS AS (ROUND(montant_ht * 1.20, 2)) STORED
);

INSERT INTO analytics.fait_ventes
    (id_vente, date_commande, id_client, id_produit,
     id_vendeur, id_region, quantite, prix_unitaire, remise_pct, montant_ht)
SELECT
    fv.id_vente,
    fv.date_commande,
    fv.id_client,
    fv.id_produit,
    fv.id_vendeur,
    fv.id_region,
    fv.quantite,
    fv.prix_unitaire,
    fv.remise_pct,
    fv.montant_ht
FROM staging.fait_ventes fv
INNER JOIN analytics.dim_clients  dc ON fv.id_client  = dc.id_client
LEFT  JOIN analytics.dim_produits dp ON fv.id_produit = dp.id_produit
WHERE fv.id_vente IS NOT NULL;
