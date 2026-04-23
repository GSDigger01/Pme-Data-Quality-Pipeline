"""
scripts/ingestion.py
─────────────────────────────────────────────────────────────────────────────
Ingestion des fichiers CSV bruts vers le schéma `raw` de PostgreSQL.

Principes :
  - pandas + SQLAlchemy  →  standard data engineering, simple et lisible
  - if_exists='replace'  →  idempotent : on peut relancer sans doublon
  - Schéma `raw`         →  données brutes, aucune transformation ici

Appelé par Airflow via PythonOperator (voir le DAG).
Peut aussi être exécuté manuellement : python scripts/ingestion.py
"""

import os
import logging
import pandas as pd
from sqlalchemy import create_engine

# ─── Logging ──────────────────────────────────────────────────────────────────

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)-8s | %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
log = logging.getLogger(__name__)

# ─── Configuration ────────────────────────────────────────────────────────────

# Les variables d'environnement sont définies dans .env et docker-compose.yml
POSTGRES_USER     = os.getenv("POSTGRES_USER",     "admin")
POSTGRES_PASSWORD = os.getenv("POSTGRES_PASSWORD", "password")
POSTGRES_HOST     = os.getenv("POSTGRES_HOST",     "postgres")
POSTGRES_PORT     = os.getenv("POSTGRES_PORT",     "5432")
POSTGRES_DB       = os.getenv("POSTGRES_DB",       "pme_data")

DATABASE_URL = (
    f"postgresql+psycopg2://{POSTGRES_USER}:{POSTGRES_PASSWORD}"
    f"@{POSTGRES_HOST}:{POSTGRES_PORT}/{POSTGRES_DB}"
)

# Répertoire contenant les CSV  (peut être surchargé via variable d'env)
RAW_DATA_DIR = os.getenv("RAW_DATA_DIR", "./data/raw")

# Correspondance fichier CSV → nom de table dans le schéma raw
# L'ordre importe : on charge les dimensions avant le fait
TABLES = [
    ("dim_regions.csv",  "dim_regions"),
    ("dim_clients.csv",  "dim_clients"),
    ("dim_produits.csv", "dim_produits"),
    ("dim_vendeurs.csv", "dim_vendeurs"),
    ("fait_ventes.csv",  "fait_ventes"),
]

# ─── Fonction principale ───────────────────────────────────────────────────────

def run_ingestion():
    """
    Charge chaque CSV dans le schéma `raw` de PostgreSQL.

    Stratégie if_exists='replace' :
      - À chaque exécution, pandas DROP + recrée la table automatiquement.
      - Garantit qu'un re-run du DAG Airflow ne crée pas de doublons.
      - En production avec de gros volumes, on pourrait passer à 'append'
        avec une gestion de watermark, mais pour ce projet c'est parfait.

    Retourne un dict de stats (nb de lignes par table) pour Airflow XCom.
    """
    log.info("Connexion à PostgreSQL : %s", DATABASE_URL.replace(POSTGRES_PASSWORD, "***"))
    engine = create_engine(DATABASE_URL)
    stats  = {}

    for filename, table_name in TABLES:
        filepath = os.path.join(RAW_DATA_DIR, filename)

        log.info("Lecture de %s ...", filepath)
        df = pd.read_csv(filepath, dtype=str)  # dtype=str : on garde tout en texte brut
                                                # le typage correct se fait en staging

        log.info("Chargement → raw.%s (%d lignes)", table_name, len(df))
        df.to_sql(
            name      = table_name,
            con       = engine,
            schema    = "raw",        # schéma DAMA : données brutes
            if_exists = "replace",    # idempotent
            index     = False,        # on ne veut pas l'index pandas comme colonne
        )

        stats[table_name] = len(df)
        log.info("✓ raw.%s chargé.", table_name)

    log.info("─" * 50)
    log.info("Ingestion terminée. Résumé :")
    for table, n in stats.items():
        log.info("  %-20s → %d lignes", table, n)

    return stats


# ─── Wrapper Airflow ──────────────────────────────────────────────────────────

def ingestion_task(**context):
    """
    Point d'entrée appelé par le PythonOperator dans le DAG Airflow.

    Le `**context` est injecté automatiquement par Airflow et contient
    des infos sur l'exécution (date, dag_run, task_instance...).

    On utilise `ti.xcom_push` pour passer les stats à la tâche suivante
    (la validation Great Expectations pourra les lire avec xcom_pull).
    """
    stats = run_ingestion()

    # XCom : mécanisme natif Airflow pour partager des données entre tâches
    context["ti"].xcom_push(key="ingestion_stats", value=stats)

    return stats


# ─── Exécution locale ─────────────────────────────────────────────────────────

if __name__ == "__main__":
    run_ingestion()
