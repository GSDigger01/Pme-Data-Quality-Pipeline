-- =============================================================================
-- sql/analytics/06_vues_kpi.sql
-- ANALYTICS : vues métier orientées BI
--
-- Ces vues sont le vrai livrables de la couche analytics.
-- Un outil BI (Metabase, Power BI, Tableau) se connecte à analytics
-- et trouve des métriques prêtes à l'emploi — pas des colonnes brutes.
--
-- Toutes les vues sont préfixées v_ pour les distinguer des tables.
-- Elles sont recalculées à chaque requête (pas de stockage physique).
-- =============================================================================


-- ─── Vue 1 : CA par vendeur ───────────────────────────────────────────────────
-- Permet de suivre la performance commerciale individuelle.
-- Utilisée pour les dashboards RH et les revues de performance.

CREATE OR REPLACE VIEW analytics.v_ca_par_vendeur AS
SELECT
    v.id_vendeur,
    v.nom_complet,
    v.equipe,
    COUNT(fv.id_vente)                          AS nb_commandes,
    SUM(fv.quantite)                            AS nb_articles_vendus,
    ROUND(SUM(fv.montant_ht), 2)                AS ca_ht_total,
    ROUND(AVG(fv.montant_ht), 2)                AS panier_moyen_ht,
    ROUND(AVG(fv.remise_pct), 1)                AS remise_moyenne_pct
FROM analytics.fait_ventes fv
JOIN analytics.dim_vendeurs v ON fv.id_vendeur = v.id_vendeur
GROUP BY v.id_vendeur, v.nom_complet, v.equipe
ORDER BY ca_ht_total DESC;


-- ─── Vue 2 : CA par région ────────────────────────────────────────────────────
-- Permet d'identifier les zones géographiques les plus performantes.
-- Base pour les cartes choroplèthes dans les dashboards BI.

CREATE OR REPLACE VIEW analytics.v_ca_par_region AS
SELECT
    r.id_region,
    r.nom_region,
    r.zone_commerciale,
    COUNT(DISTINCT fv.id_client)                AS nb_clients_actifs,
    COUNT(fv.id_vente)                          AS nb_commandes,
    ROUND(SUM(fv.montant_ht), 2)                AS ca_ht_total,
    ROUND(SUM(fv.montant_ttc), 2)               AS ca_ttc_total,
    ROUND(AVG(fv.montant_ht), 2)                AS panier_moyen_ht
FROM analytics.fait_ventes fv
JOIN analytics.dim_regions r ON fv.id_region = r.id_region
GROUP BY r.id_region, r.nom_region, r.zone_commerciale
ORDER BY ca_ht_total DESC;


-- ─── Vue 3 : CA mensuel (évolution temporelle) ───────────────────────────────
-- Courbe d'évolution du CA mois par mois.
-- Indispensable pour détecter la saisonnalité et les tendances.

CREATE OR REPLACE VIEW analytics.v_ca_mensuel AS
SELECT
    annee_commande                              AS annee,
    mois_commande                               AS mois,
    trimestre,
    TO_CHAR(date_commande, 'YYYY-MM')           AS mois_label,
    COUNT(id_vente)                             AS nb_commandes,
    COUNT(DISTINCT id_client)                   AS nb_clients_distincts,
    ROUND(SUM(montant_ht), 2)                   AS ca_ht,
    ROUND(SUM(montant_ttc), 2)                  AS ca_ttc,
    ROUND(AVG(montant_ht), 2)                   AS panier_moyen
FROM analytics.fait_ventes
GROUP BY annee_commande, mois_commande, trimestre, TO_CHAR(date_commande, 'YYYY-MM')
ORDER BY annee, mois;


-- ─── Vue 4 : CA par catégorie produit ────────────────────────────────────────
-- Analyse de la contribution de chaque famille produit au CA global.
-- Base pour le calcul du Pareto (20% des produits = 80% du CA).

CREATE OR REPLACE VIEW analytics.v_ca_par_categorie AS
SELECT
    p.categorie,
    p.sous_categorie,
    COUNT(DISTINCT fv.id_produit)               AS nb_produits_distincts,
    COUNT(fv.id_vente)                          AS nb_commandes,
    SUM(fv.quantite)                            AS nb_articles_vendus,
    ROUND(SUM(fv.montant_ht), 2)                AS ca_ht_total,
    ROUND(AVG(fv.remise_pct), 1)                AS remise_moyenne_pct,
    -- Part du CA total (fenêtre analytique)
    ROUND(
        SUM(fv.montant_ht) * 100.0
        / SUM(SUM(fv.montant_ht)) OVER (),
        1
    )                                           AS part_ca_pct
FROM analytics.fait_ventes fv
JOIN analytics.dim_produits p ON fv.id_produit = p.id_produit
GROUP BY p.categorie, p.sous_categorie
ORDER BY ca_ht_total DESC;


-- ─── Vue 5 : Panier moyen par segment client ─────────────────────────────────
-- Compare le comportement d'achat entre les segments TPE / PME / Grand compte.
-- Clé pour adapter la politique commerciale et les remises par segment.

CREATE OR REPLACE VIEW analytics.v_panier_par_segment AS
SELECT
    c.segment,
    COUNT(DISTINCT fv.id_client)                AS nb_clients,
    COUNT(fv.id_vente)                          AS nb_commandes,
    ROUND(SUM(fv.montant_ht), 2)                AS ca_ht_total,
    ROUND(AVG(fv.montant_ht), 2)                AS panier_moyen_ht,
    ROUND(AVG(fv.remise_pct), 1)                AS remise_moyenne_pct,
    -- Fréquence d'achat moyenne par client
    ROUND(
        COUNT(fv.id_vente)::NUMERIC
        / NULLIF(COUNT(DISTINCT fv.id_client), 0),
        1
    )                                           AS frequence_achat_moy
FROM analytics.fait_ventes fv
JOIN analytics.dim_clients c ON fv.id_client = c.id_client
GROUP BY c.segment
ORDER BY ca_ht_total DESC;


-- ─── Vue 6 : Clients à risque (inactivité) ───────────────────────────────────
-- Liste les clients sans commande depuis plus de 90 jours.
-- Utilisée pour déclencher des actions commerciales (relance CRM).
-- C'est le cas d'usage typique du Reverse ETL du Pack 3.

CREATE OR REPLACE VIEW analytics.v_clients_a_risque AS
SELECT
    c.id_client,
    c.raison_sociale,
    c.segment,
    r.nom_region,
    MAX(fv.date_commande)                       AS derniere_commande,
    COUNT(fv.id_vente)                          AS nb_commandes_total,
    ROUND(SUM(fv.montant_ht), 2)                AS ca_ht_total,
    -- Nombre de jours depuis la dernière commande
    CURRENT_DATE - MAX(fv.date_commande)        AS jours_depuis_commande
FROM analytics.dim_clients c
LEFT JOIN analytics.fait_ventes fv  ON c.id_client  = fv.id_client
LEFT JOIN analytics.dim_regions r   ON c.id_region  = r.id_region
GROUP BY c.id_client, c.raison_sociale, c.segment, r.nom_region
HAVING MAX(fv.date_commande) < CURRENT_DATE - INTERVAL '90 days'
    OR MAX(fv.date_commande) IS NULL
ORDER BY jours_depuis_commande DESC NULLS FIRST;
