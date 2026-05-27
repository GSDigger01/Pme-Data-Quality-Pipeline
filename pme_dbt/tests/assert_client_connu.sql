-- Test : chaque vente référence un client existant dans dim_clients
SELECT fv.id_vente, fv.id_client
FROM {{ ref('fait_ventes') }} fv
LEFT JOIN {{ ref('dim_clients') }} dc ON fv.id_client = dc.id_client
WHERE dc.id_client IS NULL
  AND fv.id_client IS NOT NULL
