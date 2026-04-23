-- =============================================================================
-- sql/staging/05_stg_fait_ventes.sql
-- RAW → STAGING : fait_ventes
--
-- Lignes filtrées (exclues du staging) :
--   1. date_commande dans le futur  → exclue
--   2. montant_ht négatif           → exclue
--   3. remise_pct hors [0, 100]     → exclue
--   4. id_vente vide                → exclue
--
-- Lignes conservées avec NULL :
--   - id_produit vide → NULL  (GX niveau 1 le détectera)
--   - id_vendeur vide → NULL  (GX niveau 1 le détectera)
--   On ne supprime pas silencieusement : on conserve et on signale.
--
-- Note technique : on cast id_produit/id_vendeur via NULLIF avant ::INTEGER
-- pour éviter une erreur de cast sur une chaîne vide.
-- =============================================================================

DROP TABLE IF EXISTS staging.fait_ventes;

CREATE TABLE staging.fait_ventes AS
SELECT
    id_vente::INTEGER                               AS id_vente,
    date_commande::DATE                             AS date_commande,
    id_client::INTEGER                              AS id_client,
    NULLIF(TRIM(id_produit), '')::INTEGER           AS id_produit,
    NULLIF(TRIM(id_vendeur), '')::INTEGER           AS id_vendeur,
    id_region::INTEGER                              AS id_region,
    quantite::INTEGER                               AS quantite,
    prix_unitaire::NUMERIC(10, 2)                   AS prix_unitaire,
    remise_pct::NUMERIC(5, 1)                       AS remise_pct,
    montant_ht::NUMERIC(10, 2)                      AS montant_ht

FROM raw.fait_ventes
WHERE
    -- Filtre 1 : pas de date future
    date_commande::DATE <= CURRENT_DATE
    -- Filtre 2 : montant positif ou nul
    AND montant_ht::NUMERIC >= 0
    -- Filtre 3 : remise dans la plage métier
    AND remise_pct::NUMERIC BETWEEN 0 AND 100
    -- Filtre 4 : id_vente obligatoire
    AND NULLIF(TRIM(id_vente), '') IS NOT NULL;
