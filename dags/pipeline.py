"""
dags/pipeline.py — PROJET_GX_AIRFLOW
─────────────────────────────────────────────────────────────────────────────
DAG principal : ingestion CSV → dbt staging → dbt analytics + Slack

Séquence des 6 tâches :
  ingestion → dbt_staging → dbt_test_staging
           → dbt_analytics → dbt_test_analytics → slack_summary

Stack : Airflow 2.9.2 | dbt Core 1.8.6 | PostgreSQL 15
Qualité : dbt-expectations (remplace GX)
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
    """Lance dbt test et envoie une alerte Slack si des tests échouent."""
    from scripts.slack_notify import notify_dbt_failure

    result = subprocess.run(
        ["dbt", "test", "--select", select],
        capture_output=True, text=True,
        cwd=DBT_DIR
    )
    if result.returncode != 0:
        notify_dbt_failure(select, result.stdout + result.stderr)
        raise Exception(f"dbt test FAILED sur {select}")
    return result.stdout


# ── Résumé Slack quotidien ────────────────────────────────────────────────────
def _slack_summary(**context):
    from scripts.slack_notify import notify_daily_summary, notify_success

    # Stats depuis XCom (poussées par ingestion_task)
    stats = context["ti"].xcom_pull(task_ids="ingestion", key="ingestion_stats") or {}

    notify_daily_summary(
        stats={
            "Lignes ingérées": sum(stats.values()),
            "Tables raw chargées": len(stats),
            "Date run": context.get("ds", ""),
        },
        date=context.get("ds", "")
    )
    notify_success(
        dag_id=context["dag"].dag_id,
        run_id=context["run_id"],
    )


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
        trigger_rule="all_done",  # s'exécute même si une tâche précédente a échoué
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
