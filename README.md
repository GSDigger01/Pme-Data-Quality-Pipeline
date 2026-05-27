# PROJET_GX_AIRFLOW — Pipeline Data Engineering PME

Pipeline production-ready démontrant les bonnes pratiques de
Data Engineering et Data Quality sur une PME fictive (fournitures de bureau B2B).

## Stack technique

| Outil | Version | Rôle |
|---|---|---|
| Apache Airflow | 2.9.2 | Orchestration (LocalExecutor) |
| dbt Core | 1.8.6 | Transformation SQL modulaire |
| dbt-expectations | ≥ 0.10.0 | Tests qualité avancés |
| PostgreSQL | 15 | Base de données (3 schémas) |
| Python | 3.11 (Docker) | Ingestion + scripts |

## Architecture

```
CSV (data/raw/) → ingestion.py → raw.* → dbt staging → dbt analytics → Power BI
                                              ↓                ↓
                                        dbt test          dbt test
                                       (critique)         (métier)
                                              ↓                ↓
                                         Slack alert      Slack alert
```

## Démarrage rapide

```bash
# 1. Copier et configurer l'environnement
cp .env.example .env

# 2. Lancer la stack
make up && make logs

# 3. Installer les packages dbt
make dbt-deps

# 4. Lancer le pipeline complet
make pipeline

# 5. Voir la documentation dbt + lineage
make dbt-docs && make dbt-serve
# → http://localhost:8081

# 6. Airflow UI
# → http://localhost:8080  (admin / admin)
```

## Structure du projet

```
PROJET_GX_AIRFLOW/
├── .env.example          # template variables d'environnement
├── Dockerfile            # image Airflow custom (Python 3.11)
├── docker-compose.yml    # stack complète (LocalExecutor)
├── requirements.txt      # dépendances Python
├── Makefile              # raccourcis commandes
├── init-db/init.sql      # création schémas raw/staging/analytics
├── scripts/
│   ├── ingestion.py      # CSV → raw.*
│   └── slack_notify.py   # notifications Slack
├── dags/pipeline.py      # DAG Airflow (6 tâches)
└── pme_dbt/
    ├── dbt_project.yml
    ├── packages.yml       # dbt-utils + dbt-expectations
    ├── profiles.yml       # connexion PostgreSQL (non versionné)
    ├── models/
    │   ├── staging/       # 5 modèles stg_* (table)
    │   └── analytics/     # 4 dims + fait + 5 vues KPI (incremental/view)
    ├── macros/audit_columns.sql
    └── tests/             # 3 tests unitaires custom
```

## Connexion Power BI

```
Hôte     : localhost
Port     : 5432
Base     : pme_data
Schéma   : analytics
User     : admin
Password : password
```

Les vues KPI sont directement disponibles comme tables dans Power BI.

## Auteur

**Francis Nogo** — Data Analyst BI & Data Quality  
PL-300 · dbt Fundamentals · Databricks  
nogodata001@gmail.com
