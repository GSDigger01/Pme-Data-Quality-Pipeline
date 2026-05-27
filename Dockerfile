# =============================================================================
# Dockerfile — PROJET_GX_AIRFLOW
# =============================================================================
# Image de base : apache/airflow:2.9.2-python3.11
# Ajouts : dbt-core, dbt-postgres, python-dotenv, pandas, requests
#
# CHOIX ARCHITECTURE AIRFLOW :
#   On utilise LocalExecutor (pas CeleryExecutor, pas KubernetesExecutor)
#   → Un seul processus scheduler sur la même machine
#   → Pas de worker séparé, pas de Redis/RabbitMQ
#
# Versions figées :
#   Airflow 2.9.2 | Python 3.11 | dbt 1.8.6
# =============================================================================

FROM apache/airflow:2.9.2-python3.11

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        libpq-dev \
        curl \
        git \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER airflow

# Téléchargement des contraintes Airflow 2.9.2 / Python 3.11
# Ce fichier impose les versions compatibles — évite tous les conflits pip
RUN curl -sSL \
    "https://raw.githubusercontent.com/apache/airflow/constraints-2.9.2/constraints-3.11.txt" \
    -o /home/airflow/constraints.txt

COPY requirements.txt /requirements.txt

RUN pip install --no-cache-dir \
    --constraint /home/airflow/constraints.txt \
    -r /requirements.txt
