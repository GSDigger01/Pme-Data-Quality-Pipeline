# =============================================================================
# Makefile — PROJET_GX_AIRFLOW
# Utilisation : make <commande>  (dans Git Bash)
# Fix Git Bash : MSYS_NO_PATHCONV=1 sur toutes les commandes docker exec
# =============================================================================

SCHEDULER    = airflow_scheduler
POSTGRES     = pme_postgres
DBT_DIR      = /opt/airflow/pme_dbt
DOCKER_EXEC  = MSYS_NO_PATHCONV=1 docker exec

help:
	@echo ""
	@echo "  PROJET_GX_AIRFLOW — Airflow + dbt Core + PostgreSQL"
	@echo "  ─────────────────────────────────────────────────────"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-26s\033[0m %s\n", $$1, $$2}'
	@echo ""

.DEFAULT_GOAL := help

# ── Stack Docker ──────────────────────────────────────────────────────────────
up:            ## Démarrer la stack (build + run)
	docker compose up --build -d
down:          ## Arrêter (données conservées)
	docker compose down
down-v:        ## Arrêter + supprimer volumes (repart de zéro)
	docker compose down -v
rebuild:       ## Reconstruire l'image (après modif Dockerfile/requirements)
	docker compose build --no-cache && docker compose up -d
status:        ## État des conteneurs
	docker compose ps
logs:          ## Logs en temps réel (Ctrl+C pour quitter)
	docker compose logs -f
logs-scheduler: ## Logs scheduler uniquement
	docker compose logs -f airflow-scheduler

# ── Connexions ────────────────────────────────────────────────────────────────
bash:          ## Shell dans le conteneur scheduler
	$(DOCKER_EXEC) -it $(SCHEDULER) bash
psql:          ## Shell PostgreSQL interactif
	$(DOCKER_EXEC) -it $(POSTGRES) psql -U admin -d pme_data

# ── Pipeline ──────────────────────────────────────────────────────────────────
ingestion:     ## Ingestion CSV → raw.* manuellement
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "RAW_DATA_DIR=/opt/airflow/data/raw python /opt/airflow/scripts/ingestion.py"

pipeline:      ## Pipeline complet sans Airflow (test rapide)
	@echo "→ 1/5 Ingestion"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "RAW_DATA_DIR=/opt/airflow/data/raw python /opt/airflow/scripts/ingestion.py"
	@echo "→ 2/5 dbt run staging"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt run --select staging.*"
	@echo "→ 3/5 dbt test staging"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt test --select staging.*"
	@echo "→ 4/5 dbt run analytics"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt run --select analytics.*"
	@echo "→ 5/5 dbt test analytics"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt test --select analytics.*"
	@echo "✅ Pipeline terminé"

# ── PostgreSQL ────────────────────────────────────────────────────────────────
check-schemas:  ## Lister les schémas
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "\dn"
check-raw:      ## Tables raw
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "\dt raw.*"
check-staging:  ## Tables staging
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "\dt staging.*"
check-analytics: ## Tables + vues analytics
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data \
		-c "\dt analytics.*" -c "\dv analytics.*"

count-all:      ## Lignes dans les 3 schémas
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c \
		"SELECT schemaname, tablename, n_live_tup AS lignes \
		FROM pg_stat_user_tables \
		WHERE schemaname IN ('raw','staging','analytics') \
		ORDER BY schemaname, tablename;"

# ── Vues KPI ──────────────────────────────────────────────────────────────────
vue-ca-vendeur:     ## Vue CA par vendeur
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "SELECT * FROM analytics.v_ca_par_vendeur;"
vue-ca-region:      ## Vue CA par région
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "SELECT * FROM analytics.v_ca_par_region;"
vue-ca-mensuel:     ## Vue CA mensuel
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "SELECT * FROM analytics.v_ca_mensuel;"
vue-clients-risque: ## Vue clients inactifs +90j
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "SELECT * FROM analytics.v_clients_a_risque LIMIT 10;"
vue-panier:         ## Vue panier par segment
	$(DOCKER_EXEC) $(POSTGRES) psql -U admin -d pme_data -c "SELECT * FROM analytics.v_panier_par_segment;"

# ── dbt ───────────────────────────────────────────────────────────────────────
dbt-debug:          ## Tester la connexion dbt → PostgreSQL
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt debug"
dbt-deps:           ## Installer packages (dbt-utils + dbt-expectations)
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt deps"
dbt-staging:        ## dbt run staging
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt run --select staging.*"
dbt-test-staging:   ## dbt test staging
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt test --select staging.*"
dbt-analytics:      ## dbt run analytics
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt run --select analytics.*"
dbt-test-analytics: ## dbt test analytics
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt test --select analytics.*"
dbt-build:          ## dbt build (run + test)
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt build"
dbt-test-store:     ## Tests avec stockage des échecs en base
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt test --store-failures"
dbt-docs:           ## Générer la documentation dbt
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt docs generate"
dbt-serve:          ## Servir la doc sur http://localhost:8081
	@echo "→ http://localhost:8081"
	$(DOCKER_EXEC) $(SCHEDULER) bash -c "cd $(DBT_DIR) && dbt docs serve --host 0.0.0.0 --port 8081"

# ── Airflow ───────────────────────────────────────────────────────────────────
dag-trigger:   ## Déclencher le DAG manuellement
	$(DOCKER_EXEC) $(SCHEDULER) airflow dags trigger pipeline_pme
dag-status:    ## Statut du dernier run
	$(DOCKER_EXEC) $(SCHEDULER) airflow dags list-runs -d pipeline_pme
dag-list:      ## Lister les DAGs
	$(DOCKER_EXEC) $(SCHEDULER) airflow dags list

# ── Nettoyage ─────────────────────────────────────────────────────────────────
clean-docker:  ## Supprimer images inutilisées (récupère 2-4 GB)
	docker image prune -f && docker builder prune -f
clean-logs:    ## Vider les logs locaux
	rm -rf logs/*

.PHONY: help up down down-v rebuild status logs logs-scheduler bash psql \
        ingestion pipeline check-schemas check-raw check-staging \
        check-analytics count-all vue-ca-vendeur vue-ca-region vue-ca-mensuel \
        vue-clients-risque vue-panier dbt-debug dbt-deps dbt-staging \
        dbt-test-staging dbt-analytics dbt-test-analytics dbt-build \
        dbt-test-store dbt-docs dbt-serve dag-trigger dag-status dag-list \
        clean-docker clean-logs
