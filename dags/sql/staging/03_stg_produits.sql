-- =============================================================================
-- sql/staging/03_stg_produits.sql
-- RAW → STAGING : dim_produits
--
-- Erreurs corrigées ici :
--   1. Dédoublonnage sur libelle
--   2. categorie : INITCAP normalise "papeterie" → "Papeterie"
--   3. prix_catalogue = 0  → NULL  (prix non valide)
--   4. sous_categorie vide → NULL
-- =============================================================================

DROP TABLE IF EXISTS staging.dim_produits;

CREATE TABLE staging.dim_produits AS
SELECT
    id_produit::INTEGER                     AS id_produit,
    TRIM(libelle)                           AS libelle,

    -- INITCAP règle l'incohérence de casse entre les lignes
    INITCAP(TRIM(categorie))                AS categorie,

    NULLIF(TRIM(sous_categorie), '')        AS sous_categorie,

    -- Prix à 0 = donnée invalide → NULL
    -- Le produit reste dans le référentiel mais sera signalé par GX
    CASE
        WHEN prix_catalogue::NUMERIC > 0
        THEN prix_catalogue::NUMERIC(10, 2)
        ELSE NULL
    END                                     AS prix_catalogue,

    TRIM(unite)                             AS unite

FROM (
    SELECT DISTINCT ON (TRIM(libelle)) *
    FROM raw.dim_produits
    WHERE NULLIF(TRIM(libelle), '') IS NOT NULL
    ORDER BY TRIM(libelle), id_produit::INTEGER ASC
) dedup;
