-- models/staging/stg_produits.sql
-- RAW → STAGING : dim_produits
-- Corrections : dedup sur libelle, INITCAP categorie, prix=0→NULL
{{ config(materialized='table') }}

WITH dedup AS (
    SELECT DISTINCT ON (TRIM(libelle)) *
    FROM {{ source('raw', 'dim_produits') }}
    WHERE NULLIF(TRIM(libelle), '') IS NOT NULL
    ORDER BY TRIM(libelle), id_produit::INTEGER ASC
)
SELECT
    id_produit::INTEGER                     AS id_produit,
    TRIM(libelle)                           AS libelle,
    INITCAP(TRIM(categorie))                AS categorie,   -- règle casse "papeterie"→"Papeterie"
    NULLIF(TRIM(sous_categorie), '')        AS sous_categorie,
    CASE
        WHEN prix_catalogue::NUMERIC > 0 THEN prix_catalogue::NUMERIC(10, 2)
        ELSE NULL                            -- prix=0 invalide → NULL
    END                                     AS prix_catalogue,
    TRIM(unite)                             AS unite,
    {{ audit_columns() }}
FROM dedup
