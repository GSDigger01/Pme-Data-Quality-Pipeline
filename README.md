<!-- BANNIERE — Remplacer par votre bannière Canva -->
<p align="center">
  <img src="assets/Banner.png" alt="PME Data Quality Pipeline Banner" width="80%"/>
</p>

<br/>

<p align="center">
  <img src="https://img.shields.io/badge/Apache%20Airflow-2.9.2-017CEE?style=for-the-badge&logo=apacheairflow&logoColor=white"/>
  <img src="https://img.shields.io/badge/dbt%20Core-1.8.6-FF694B?style=for-the-badge&logo=dbt&logoColor=white"/>
  <img src="https://img.shields.io/badge/PostgreSQL-15-4169E1?style=for-the-badge&logo=postgresql&logoColor=white"/>
  <img src="https://img.shields.io/badge/Docker-Containerized-2496ED?style=for-the-badge&logo=docker&logoColor=white"/>
  <img src="https://img.shields.io/badge/Slack-Alerts-4A154B?style=for-the-badge&logo=slack&logoColor=white"/>
</p>

<br/>

> **End-to-end data quality pipeline** designed for SMEs — automating ingestion,
> transformation, validation and real-time alerting on a B2B office supplies dataset.

---

## Business Value

Most SMEs have data. Very few have **reliable** data.

This project demonstrates how a modern data pipeline eliminates the most common
business pain points :

| Problem | Solution |
|---|---|
| Reports showing conflicting numbers | Single source of truth in `analytics` schema |
| Hours lost reconciling Excel files | Fully automated daily pipeline |
| Anomalies discovered too late | Real-time Slack alerts before dashboards are impacted |
| No visibility on what's running | Airflow UI + dbt lineage documentation |
| Decisions based on gut feeling | KPI views ready for Power BI |

---

## Pipeline Overview

<!-- IMAGE PIPELINE — Remplacer le chemin ci-dessous par votre capture -->
<p align="center">
  <img src="assets/Pipeline.png" alt="Pipeline Architecture" width="90%"/>
  <br/>
  <em>End-to-end pipeline :  sources → raw → staging → analytics </em>
</p>

<br/>

The pipeline runs through **3 PostgreSQL layers** :

```
CSV Sources  →  raw.*  →  staging.*  →  analytics.*  →  Slack / Power BI
                  ↑            ↑              ↑
               Ingestion   dbt models     dbt models
               (Python)    + tests        + KPI views
```

| Layer | Role |
|---|---|
| `raw` | Exact mirror of CSV sources — no transformation |
| `staging` | Cleaned, typed, deduplicated data |
| `analytics` | Business-ready dimensions, fact table, and KPI views |

---

## Orchestration — Apache Airflow

The entire pipeline is orchestrated by a single Airflow DAG with **6 tasks** :

<!-- IMAGE DAG AIRFLOW — Remplacer le chemin ci-dessous par votre capture -->
<p align="center">
  <img src="assets/DAG_Airflow.png" alt="Airflow DAG - All tasks green" width="90%"/>
  <br/>
  <em>All 6 tasks completed successfully — Airflow Graph View</em>
</p>

<br/>

```
ingestion → dbt_staging → dbt_test_staging → dbt_analytics → dbt_test_analytics → slack_summary
```

Each task has a specific operator chosen for the right reasons :
- Data ingestion and validation tasks use **PythonOperator** (custom logic + Slack integration)
- dbt transformation tasks use **BashOperator** (native CLI execution)

---

## Data Quality — dbt Core + dbt-expectations

Data quality is enforced at **two levels** :

**Staging (blocking)** — if a test fails, analytics is not populated :
- Null checks on mandatory fields
- Email format validation
- Business range checks (e.g. discount between 0% and 100%)
- Referential integrity between tables

**Analytics (alerting)** — anomalies trigger a Slack alert without blocking :
- Row count within expected bounds
- KPI coherence checks

> Tests are declared in YAML alongside each model.
> Failed rows are stored in a dedicated audit schema for investigation.

---

## Real-time Monitoring — Slack

The pipeline sends targeted Slack notifications :

<!-- IMAGE SLACK — Remplacer le chemin ci-dessous par votre capture -->
<p align="center">
  <img src="assets/Slack_notif.jpg" alt="Slack Pipeline Notifications" width="20%"/>
  <br/>
  <em>top: test failure alert with details ; Down: success summary with row counts</em>
</p>

<br/>

| Event | Notification |
|---|---|
| dbt test failure | Immediate alert with test name and error details |
| Pipeline success | Summary with row counts per table |

---

## Tech Stack

| Tool | Version | Role |
|---|---|---|
| Apache Airflow | 2.9.2 | Orchestration — LocalExecutor |
| dbt Core | 1.8.6 | SQL transformation |
| dbt-expectations | ≥ 0.10.0 | Advanced data quality tests |
| PostgreSQL | 15 | 3-layer data warehouse |
| Python | 3.11 | Ingestion + Slack notifications |
| Docker Compose | — | Containerized stack |
| Power BI | — | Analytics layer connection |

---

## KPI Views available in analytics

| View | Business Use |
|---|---|
| `v_ca_par_vendeur` | Sales performance by rep |
| `v_ca_par_region` | Revenue by commercial region |
| `v_ca_mensuel` | Monthly revenue trend |
| `v_ca_par_categorie` | Pareto analysis by product category |
| `v_panier_par_segment` | Basket size by client segment (TPE/PME) |
| `v_clients_a_risque` | Inactive clients (90+ days) — CRM trigger |

---

## Getting Started

> **Prerequisites :** Docker Desktop, Git, Make

```bash
# 1. Clone the repository
git clone https://github.com/ton-username/projet-gx-airflow.git
cd projet-gx-airflow

# 2. Configure environment
cp .env.example .env
# Edit .env with your credentials

# 3. Start the stack
make up

# 4. Install dbt packages
make dbt-deps

# 5. Run the full pipeline
make pipeline

# 6. Open Airflow UI
# http://localhost:8080  (admin / admin)
```

---

## Key Makefile Commands

```bash
make up                  # Start the full stack
make pipeline            # Run full pipeline manually
make dag-trigger         # Trigger Airflow DAG
make count-all           # Check row counts across all 3 schemas
make dbt-docs            # Generate dbt documentation
make dbt-serve           # Browse lineage at http://localhost:8081
make clean-docker        # Reclaim disk space
```

---

## About

Built as a portfolio project demonstrating production-grade data engineering practices
applicable to SME contexts — where data exists but is rarely reliable or actionable.

**Author :** Francis Nogo — Data Analyst BI & Data Quality
**Certifications :** Microsoft PL-300 · dbt Fundamentals 
**Contact :** [nogodata001@gmail.com](mailto:nogodata001@gmail.com)
**Company :** [ASC-BI](https://linkedin.com/in/francis-nogo)

---

<p align="center">
  <em>If this project resonates with a challenge you're facing in your organization,
  feel free to reach out.</em>
</p>
