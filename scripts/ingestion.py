"""
scripts/ingestion.py — VERSION WSL/Ubuntu
─────────────────────────────────────────────────────────────────────────────
Modifications vs version Windows :
  - RAW_DATA_DIR revient via os.getenv() — plus de hardcoding nécessaire
    (WSL n'a pas le bug de conversion de chemin de Git Bash/Windows)
  - load_dotenv() fonctionne normalement depuis Ubuntu
"""

import os
import logging
import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv

load_dotenv()

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)-8s | %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
log = logging.getLogger(__name__)

_USER = os.getenv("POSTGRES_USER")
_PASS = os.getenv("POSTGRES_PASSWORD")
_HOST = os.getenv("POSTGRES_HOST")
_PORT = os.getenv("POSTGRES_PORT", "5432")
_DB   = os.getenv("POSTGRES_DB")

DATABASE_URL = f"postgresql+psycopg2://{_USER}:{_PASS}@{_HOST}:{_PORT}/{_DB}"

# WSL : os.getenv fonctionne correctement — plus de bug de conversion de chemin
RAW_DATA_DIR = os.getenv("RAW_DATA_DIR", "/opt/airflow/data/raw")

TABLES = [
    ("dim_regions.csv",  "dim_regions"),
    ("dim_clients.csv",  "dim_clients"),
    ("dim_produits.csv", "dim_produits"),
    ("dim_vendeurs.csv", "dim_vendeurs"),
    ("fait_ventes.csv",  "fait_ventes"),
]


def run_ingestion() -> dict:
    log.info("Connexion : %s", DATABASE_URL.replace(_PASS or "", "***"))
    engine = create_engine(DATABASE_URL)
    stats  = {}

    for filename, table_name in TABLES:
        filepath = os.path.join(RAW_DATA_DIR, filename)
        if not os.path.exists(filepath):
            raise FileNotFoundError(f"{filepath} n'existe pas.")

        log.info("Lecture  <- %s", filepath)
        df = pd.read_csv(filepath, dtype=str)

        log.info("Chargement -> raw.%-20s (%d lignes)", table_name, len(df))
        df.to_sql(name=table_name, con=engine, schema="raw",
                  if_exists="replace", index=False)

        stats[table_name] = len(df)
        log.info("ok  raw.%s", table_name)

    log.info("-" * 52)
    log.info("Ingestion terminee — total : %d lignes", sum(stats.values()))
    for table, n in stats.items():
        log.info("  %-22s  %d lignes", table, n)
    return stats


def ingestion_task(**context) -> dict:
    stats = run_ingestion()
    context["ti"].xcom_push(key="ingestion_stats", value=stats)
    return stats


if __name__ == "__main__":
    run_ingestion()
