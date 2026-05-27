-- models/staging/stg_fait_ventes.sql
-- RAW → STAGING : fait_ventes
-- Filtrage des lignes invalides (dates futures, montants négatifs, remises hors plage)
{{ config(materialized='table') }}

SELECT
    id_vente::INTEGER                               AS id_vente,
    date_commande::DATE                             AS date_commande,
    id_client::INTEGER                              AS id_client,
    NULLIF(TRIM(id_produit), '')::INTEGER           AS id_produit,   -- NULL si vide (erreur conservée)
    NULLIF(TRIM(id_vendeur), '')::INTEGER           AS id_vendeur,   -- NULL si vide (erreur conservée)
    id_region::INTEGER                              AS id_region,
    quantite::INTEGER                               AS quantite,
    prix_unitaire::NUMERIC(10, 2)                   AS prix_unitaire,
    remise_pct::NUMERIC(5, 1)                       AS remise_pct,
    montant_ht::NUMERIC(10, 2)                      AS montant_ht,
    {{ audit_columns() }}
FROM {{ source('raw', 'fait_ventes') }}
WHERE
    date_commande::DATE <= CURRENT_DATE         -- pas de date future
    AND montant_ht::NUMERIC >= 0                -- pas de montant négatif
    AND remise_pct::NUMERIC BETWEEN 0 AND 100   -- remise dans la plage métier
    AND NULLIF(TRIM(id_vente), '') IS NOT NULL  -- id_vente obligatoire
