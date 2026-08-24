-- Test : aucun montant HT négatif
SELECT id_vente, montant_ht
FROM {{ ref('stg_fait_ventes') }}
WHERE montant_ht < 0
