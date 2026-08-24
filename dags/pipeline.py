"""
dags/pipeline.py — PROJET_GX_AIRFLOW
─────────────────────────────────────────────────────────────────────────────
DAG principal : ingestion CSV → dbt staging → dbt analytics + Slack

Séquence des 6 tâches :
  ingestion → dbt_staging → dbt_test_staging
           → dbt_analytics → dbt_test_analytics → slack_summary

Stack : Airflow 2.9.2 | dbt Core 1.8.6 | PostgreSQL 15
"""

import importlib.util
import subprocess
from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.operators.bash import BashOperator

DBT_DIR = "/opt/airflow/pme_dbt"

default_args = {
    "owner": "data_team",
    "retries": 1,
    "retry_delay": timedelta(minutes=5),
    "email_on_failure": False,
}


# ── Import dynamique de ingestion.py ──────────────────────────────────────────
def _ingestion_task(**context):
    spec = importlib.util.spec_from_file_location(
        "ingestion", "/opt/airflow/scripts/ingestion.py"
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.ingestion_task(**context)


# ── dbt test avec alerte Slack si échec ───────────────────────────────────────
def _dbt_test_with_alert(select: str, **context):
    import importlib.util

    spec = importlib.util.spec_from_file_location(
        "slack_notify",
        "/opt/airflow/scripts/slack_notify.py"
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)

    result = subprocess.run(
        ["dbt", "test", "--select", select],
        capture_output=True, text=True,
        cwd="/opt/airflow/pme_dbt"
    )
    if result.returncode != 0:
        mod.notify_dbt_failure(select, result.stdout + result.stderr)
        raise Exception(f"dbt test FAILED sur {select}")
    return result.stdout


# ── Résumé Slack quotidien ────────────────────────────────────────────────────
def _slack_summary(**context):
    import importlib.util

    spec = importlib.util.spec_from_file_location(
        "slack_notify", "/opt/airflow/scripts/slack_notify.py"
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)

    stats = context["ti"].xcom_pull(
        task_ids="ingestion",
        key="ingestion_stats"
    ) or {}

    # Un seul message qui contient tout
    import requests, os
    from datetime import datetime

    webhook = os.getenv("SLACK_WEBHOOK_URL", "")
    if webhook:
        message = {
            "text": (
                f"✅ *Pipeline PME terminé avec succès*\n"
                f"DAG : `{context['dag'].dag_id}`\n"
                f"Run : `{context['run_id']}`\n"
                f"Date : {datetime.now().strftime('%Y-%m-%d %H:%M')}\n"
                f"\n"
                f"📊 *Données chargées :*\n"
                + "\n".join(
                    f"  • `{table}` : *{n} lignes*"
                    for table, n in stats.items()
                ) or "  • Aucune stat disponible"
            )
        }
        requests.post(webhook, json=message, timeout=5)


# ── DAG ───────────────────────────────────────────────────────────────────────
with DAG(
    dag_id="pipeline_pme",
    description="Ingestion → dbt staging → dbt analytics + Slack",
    default_args=default_args,
    start_date=datetime(2024, 1, 1),
    schedule_interval="@daily",
    catchup=False,
    tags=["pme", "dbt", "ingestion"],
) as dag:

    ingestion = PythonOperator(
        task_id="ingestion",
        python_callable=_ingestion_task,
    )

    dbt_staging = BashOperator(
        task_id="dbt_staging",
        bash_command=f"cd {DBT_DIR} && dbt run --select staging.*",
    )

    dbt_test_staging = PythonOperator(
        task_id="dbt_test_staging",
        python_callable=_dbt_test_with_alert,
        op_kwargs={"select": "staging.*"},
    )

    dbt_analytics = BashOperator(
        task_id="dbt_analytics",
        bash_command=f"cd {DBT_DIR} && dbt run --select analytics.*",
    )

    dbt_test_analytics = PythonOperator(
        task_id="dbt_test_analytics",
        python_callable=_dbt_test_with_alert,
        op_kwargs={"select": "analytics.*"},
    )

    slack_summary = PythonOperator(
        task_id="slack_summary",
        python_callable=_slack_summary,
        trigger_rule="all_done", 
    )

    # ── Dépendances ────────────────────────────────────────────────────────────
    (
        ingestion
        >> dbt_staging
        >> dbt_test_staging
        >> dbt_analytics
        >> dbt_test_analytics
        >> slack_summary
    )
