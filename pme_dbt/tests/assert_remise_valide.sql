-- Test : aucune remise hors [0, 100%]
-- Si ce SELECT retourne des lignes → test ÉCHOUE
SELECT id_vente, remise_pct
FROM {{ ref('stg_fait_ventes') }}
WHERE remise_pct < 0 OR remise_pct > 100
