-- =============================================================================
-- sql/staging/04_stg_vendeurs.sql
-- RAW → STAGING : dim_vendeurs
--
-- Erreurs corrigées ici :
--   1. INITCAP sur prenom / nom
--   2. Email en minuscules
--   3. manager vide → NULL conservé (valide : senior sans N+1 assigné)
-- =============================================================================

DROP TABLE IF EXISTS staging.dim_vendeurs;

CREATE TABLE staging.dim_vendeurs AS
SELECT
    id_vendeur::INTEGER             AS id_vendeur,
    INITCAP(TRIM(prenom))           AS prenom,
    INITCAP(TRIM(nom))              AS nom,
    LOWER(TRIM(email_vendeur))      AS email_vendeur,
    TRIM(equipe)                    AS equipe,
    NULLIF(TRIM(manager), '')       AS manager

FROM raw.dim_vendeurs
WHERE NULLIF(TRIM(id_vendeur), '') IS NOT NULL;
