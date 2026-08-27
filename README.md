<!-- Bannière : remplacer par votre visuel Canva -->
<p align="center">
  <img src="assets/Banner.png" alt="PME Data Quality Pipeline Banner" width="80%"/>
</p>

<br/>

<p align="center">
  <img src="https://img.shields.io/badge/Apache%20Airflow-2.9.2-017CEE?style=for-the-badge&logo=apacheairflow&logoColor=white"/>
  <img src="https://img.shields.io/badge/dbt%20Core-1.8.6-FF694B?style=for-the-badge&logo=dbt&logoColor=white"/>
  <img src="https://img.shields.io/badge/PostgreSQL-15-4169E1?style=for-the-badge&logo=postgresql&logoColor=white"/>
  <img src="https://img.shields.io/badge/Docker-Conteneurisé-2496ED?style=for-the-badge&logo=docker&logoColor=white"/>
  <img src="https://img.shields.io/badge/Slack-Alertes-4A154B?style=for-the-badge&logo=slack&logoColor=white"/>
</p>

<br/>

# Pipeline de Qualité des Données · PME

> Pipeline data **de bout en bout** conçu pour les PME et TPE : ingestion, transformation,
> validation et alertes en temps réel sur un jeu de données B2B de fournitures de bureau.

<br/>

## Valeur métier

La plupart des PME ont des données. Très peu en ont des **fiables**.

| Problème | Solution |
|---|---|
| Rapports contradictoires | Source de vérité unique dans le schéma `analytics` |
| Heures perdues à réconcilier des fichiers | Pipeline quotidien entièrement automatisé |
| Anomalies découvertes trop tard | Alertes Slack avant d'impacter les dashboards |
| Aucune visibilité sur ce qui tourne | Interface Airflow + lineage dbt |
| Décisions prises à l'instinct | Vues KPI prêtes pour Power BI |

<br/>

## Architecture du pipeline

<p align="center">
  <img src="assets/Pipeline.png" alt="Architecture du pipeline" width="90%"/>
  <br/>
  <em>Flux complet : sources CSV · raw · staging · analytics</em>
</p>

<br/>

Le pipeline transite par **3 schémas PostgreSQL** :

```
Sources CSV  →  raw.*  →  staging.*  →  analytics.*  →  Slack / Power BI
                  ↑            ↑              ↑
               Ingestion   Modèles dbt    Modèles dbt
               (Python)    + tests        + vues KPI
```

| Schéma | Rôle |
|---|---|
| `raw` | Miroir exact des sources CSV, sans transformation |
| `staging` | Données nettoyées, typées et dédoublonnées |
| `analytics` | Dimensions, table de faits et vues KPI prêtes pour la BI |

<br/>

## Orchestration · Apache Airflow

<p align="center">
  <img src="assets/DAG_Airflow.png" alt="DAG Airflow · toutes les tâches réussies" width="90%"/>
  <br/>
  <em>Les 6 étapes complétées avec succès · Vue graphe Airflow</em>
</p>

<br/>

```
ingestion · dbt_staging · dbt_test_staging · dbt_analytics · dbt_test_analytics · slack_summary
```

Les tâches d'ingestion et de validation utilisent le **PythonOperator** (logique métier + Slack).
Les transformations dbt utilisent le **BashOperator** (exécution CLI native).

<br/>

## Qualité des données · dbt Core

La qualité est contrôlée à **deux niveaux** :

**Staging (bloquant) :** si un test échoue, analytics n'est pas alimenté.
- Champs obligatoires non nuls
- Validation du format des emails
- Contrôles métier (ex. remise entre 0 % et 100 %)
- Intégrité référentielle entre les tables

**Analytics (alertant) :** les anomalies déclenchent une alerte Slack sans bloquer.
- Volumes dans les plages attendues
- Cohérence des indicateurs clés

> Les tests sont déclarés en YAML aux côtés de chaque modèle.
> Les lignes en échec sont stockées dans un schéma d'audit dédié pour investigation.

<br/>

## Lineage et gouvernance · dbt

Le lineage dbt retrace l'origine de chaque donnée, du fichier source jusqu'à la vue KPI finale.
Il constitue un élément clé de **gouvernance** : chaque transformation est documentée,
versionnée et traçable.

<p align="center">
  <img src="assets/Lineage_dim_clients.png" alt="Lineage dbt · dim_clients" width="90%"/>
  <br/>
  <em>Lineage de la dimension clients · de raw.dim_clients jusqu'à analytics.dim_clients</em>
</p>

<br/>

**Ce que le lineage apporte concrètement :**

| Bénéfice | Impact |
|---|---|
| Traçabilité complète | On sait exactement d'où vient chaque colonne et quelle règle s'y applique |
| Détection d'impact | Modifier un modèle upstream identifie immédiatement les modèles affectés |
| Confiance dans les données | Les équipes métier savent ce qui a été nettoyé et pourquoi |
| Conformité | Base documentée et auditée, utile pour tout projet de gouvernance (DAMA, RGPD) |

<br/>

## Monitoring · Slack

<p align="center">
  <img src="assets/Slack_notif.jpg" alt="Notifications Slack du pipeline" width="20%"/>
  <br/>
  <em>Haut : alerte d'échec de test avec détail · Bas : résumé de succès avec volumes</em>
</p>

<br/>

| Événement | Notification |
|---|---|
| Échec d'un test dbt | Alerte immédiate avec le nom du test et les détails |
| Pipeline terminé | Résumé avec le nombre de lignes chargées par table |

<br/>

## Stack technique

| Outil | Version | Rôle |
|---|---|---|
| Apache Airflow | 2.9.2 | Orchestration · LocalExecutor |
| dbt Core | 1.8.6 | Transformation SQL modulaire |
| dbt-expectations | ≥ 0.10.0 | Tests de qualité avancés |
| PostgreSQL | 15 | Entrepôt de données 3 couches |
| Python | 3.11 | Ingestion + notifications |
| Docker Compose | · | Stack conteneurisée |
| Power BI | · | Connexion à la couche analytics |

<br/>

## Vues KPI disponibles dans analytics

| Vue | Usage métier |
|---|---|
| `v_ca_par_vendeur` | Performance commerciale par représentant |
| `v_ca_par_region` | Chiffre d'affaires par région commerciale |
| `v_ca_mensuel` | Tendance mensuelle du CA |
| `v_ca_par_categorie` | Analyse Pareto par catégorie produit |
| `v_panier_par_segment` | Panier moyen par segment client (TPE/PME) |
| `v_clients_a_risque` | Clients inactifs depuis plus de 90 jours · déclencheur CRM |

<br/>

## Démarrage rapide

> Prérequis : Docker Desktop, Git, Make

```bash
# Cloner le dépôt
git clone https://github.com/ton-username/projet-gx-airflow.git
cd projet-gx-airflow

# Configurer l'environnement
cp .env.example .env

# Démarrer la stack
make up

# Installer les packages dbt et lancer le pipeline
make dbt-deps && make pipeline

# Accéder à l'interface Airflow
# http://localhost:8080  ·  admin / admin
```

<br/>

## À propos

Projet portfolio démontrant les bonnes pratiques de Data Engineering applicables
aux contextes PME, là où les données existent mais sont rarement fiables ou exploitables.

**Auteur :** Francis Nogo · Data Analyst BI & Data Quality  
**Certifications :** Microsoft PL-300 · dbt Fundamentals  
**Contact :** [nogodata001@gmail.com](mailto:nogodata001@gmail.com)  
**Entreprise :** [ASC-BI](https://linkedin.com/in/francis-nogo)

<br/>

<p align="center">
  <em>Ce projet répond à un problème que vous rencontrez dans votre organisation ? N'hésitez pas à me contacter.</em>
</p>
