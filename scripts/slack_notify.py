"""
scripts/slack_notify.py
─────────────────────────────────────────────────────────────────────────────
Notifications Slack via Incoming Webhook.

Configuration requise dans .env :
  SLACK_WEBHOOK_URL=https://hooks.slack.com/services/XXX/YYY/ZZZ

Obtenir un webhook :
  api.slack.com → Apps → Create App → Incoming Webhooks → Activate → Add to Workspace
"""

import os
import logging
import requests
from datetime import datetime

log = logging.getLogger(__name__)

WEBHOOK_URL = os.getenv("SLACK_WEBHOOK_URL", "")


def _send(payload: dict) -> bool:
    if not WEBHOOK_URL:
        log.warning("SLACK_WEBHOOK_URL non défini — notification ignorée.")
        return False
    try:
        r = requests.post(WEBHOOK_URL, json=payload, timeout=5)
        r.raise_for_status()
        return True
    except Exception as e:
        log.error("Erreur Slack : %s", e)
        return False


def notify_success(dag_id: str, run_id: str, duration_s: float = 0):
    """Notification de fin de pipeline réussi."""
    _send({"text": (
        f"✅ *Pipeline terminé avec succès*\n"
        f"DAG : `{dag_id}`\n"
        f"Run : `{run_id}`\n"
        f"Durée : {duration_s:.0f}s\n"
        f"Date : {datetime.now().strftime('%Y-%m-%d %H:%M')}"
    )})


def notify_dbt_failure(model: str, error_output: str):
    """Alerte si des tests dbt échouent."""
    _send({"text": (
        f"🚨 *Tests dbt échoués* sur `{model}`\n"
        f"```{error_output[-400:]}```\n"
        f"→ Vérifier : `make dbt-test-{model.split('.')[0]}`"
    )})


def notify_daily_summary(stats: dict, date: str = ""):
    """Résumé quotidien des métriques clés."""
    lines = "\n".join(f"  • {k}: *{v}*" for k, v in stats.items())
    _send({"text": (
        f"📊 *Résumé quotidien — PME Fournitures*\n"
        f"Date : {date or datetime.now().strftime('%Y-%m-%d')}\n"
        f"{lines}"
    )})


def notify_pipeline_failure(dag_id: str, task_id: str, error: str):
    """Alerte générique si une tâche du DAG échoue."""
    _send({"text": (
        f"❌ *Tâche en échec*\n"
        f"DAG : `{dag_id}` → Tâche : `{task_id}`\n"
        f"```{str(error)[:300]}```"
    )})
