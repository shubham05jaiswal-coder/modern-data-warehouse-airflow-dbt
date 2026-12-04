# Modern Data Warehouse — Airflow, dbt, PostgreSQL and Power BI

An end-to-end retail data engineering portfolio project. Python validates and ingests CSV data into PostgreSQL, dbt transforms raw records into staging, dimensional, fact and reporting models, and Apache Airflow orchestrates the workflow. Power BI can consume the daily sales mart.

> **Demo scope:** synthetic data and a local Docker Compose environment. This is a learning/portfolio project, not a production deployment.

## Project highlights

- Python ingestion with explicit data contracts and validation.
- PostgreSQL raw, staging, dimensional, fact and mart layers.
- dbt generic tests for uniqueness, not-null, accepted values and relationships, plus a singular SQL quality test.
- Airflow DAG orchestration: ingestion → dbt run → dbt test.
- Docker Compose local environment.
- pytest and dbt parse checks in GitHub Actions.
- Power BI dashboard instructions and DAX measures for daily sales KPIs.

## Architecture

```mermaid
flowchart LR
    A[CSV files] --> B[Python validation and ingestion]
    B --> C[(PostgreSQL raw)]
    C --> D[dbt staging]
    D --> E[Dimensions and fact]
    E --> F[Daily sales mart]
    F --> G[Power BI]
    H[Apache Airflow] --> B
    H --> I[dbt run]
    I --> D
    H --> J[dbt test]
```

See [detailed architecture](docs/architecture.md).

## Technology stack

| Area | Technology |
|---|---|
| Ingestion | Python 3.11, pandas, SQLAlchemy |
| Database | PostgreSQL 16 |
| Transformation | dbt Core, dbt-postgres |
| Orchestration | Apache Airflow 2.10 |
| Local environment | Docker Compose |
| Unit tests / CI | pytest, GitHub Actions |
| BI | Microsoft Power BI Desktop |

## Repository structure

```text
.
├── .github/workflows/ci.yml
├── dags/warehouse_pipeline.py
├── data/                         # Synthetic CSV input
├── dbt/
│   ├── dbt_project.yml
│   ├── profiles.yml
│   ├── models/
│   │   ├── sources.yml
│   │   ├── staging/
│   │   └── marts/
│   └── tests/
├── docs/
│   ├── architecture.md
│   └── screenshots/
├── powerbi/
│   ├── README.md
│   └── measures.dax
├── src/ingest.py
├── tests/test_ingest.py
├── .env.example
├── .gitignore
├── Dockerfile
├── docker-compose.yml
└── requirements.txt
```

## Run locally with Docker Desktop

### Prerequisites

- Docker Desktop with the Docker Compose plugin.
- At least 4 GB RAM available for Docker.
- PowerShell on Windows, or a terminal on macOS/Linux.

### 1. Clone and configure

```powershell
git clone https://github.com/shubham05jaiswal-coder/modern-data-warehouse-airflow-dbt.git
cd modern-data-warehouse-airflow-dbt
Copy-Item .env.example .env
```

On macOS/Linux, use `cp .env.example .env` instead.

The checked-in `.env.example` contains local demo defaults. Keep your real `.env` untracked; never commit secrets.

### 2. Build and start

```powershell
docker compose up --build -d
docker compose ps
```

Wait until PostgreSQL reports healthy and Airflow has completed startup. If Airflow is still starting, inspect:

```powershell
docker compose logs --tail=100 airflow
```

### 3. Open Airflow

Open <http://localhost:8080> (or the host port configured under `airflow.ports` in your Compose file).

Airflow Standalone creates a local admin account and prints its generated password in the Airflow logs. Retrieve the current credentials from your own logs:

```powershell
docker compose logs airflow
```

Do not publish the generated password or reuse it outside this local demo.

### 4. Trigger the pipeline

In Airflow:

1. Find `warehouse_pipeline`.
2. Unpause it if it is paused.
3. Open the DAG and select **Trigger DAG**.
4. Monitor `ingest_csv_to_raw`, `dbt_run` and `dbt_test` until they finish.

You can also trigger from PowerShell:

```powershell
docker compose exec airflow airflow dags trigger warehouse_pipeline
```

### 5. Verify raw and analytics tables

```powershell
docker compose exec warehouse psql -U warehouse -d analytics -c "SELECT table_name FROM information_schema.tables WHERE table_schema = 'raw' ORDER BY table_name;"
docker compose exec warehouse psql -U warehouse -d analytics -c "SELECT * FROM analytics.mart_daily_sales ORDER BY order_date;"
```

The sample input is intentionally small. Exact row counts depend on the CSV files and the latest successful run.

### 6. Stop services

```powershell
docker compose down
```

This stops containers but retains the named PostgreSQL volume. To permanently delete the local database volume and its data, use `docker compose down -v` only when you intentionally want a clean reset.

## Run tests and dbt checks

With Python 3.11 installed:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
pytest -q
dbt parse --project-dir dbt --profiles-dir dbt
```

For a local shell outside Docker, configure `dbt/profiles.yml` to point to `localhost` and the mapped PostgreSQL port, or run dbt inside the Airflow container where the Compose hostname `warehouse` resolves.

The dbt integration tests require the raw source tables to exist. Trigger the Airflow pipeline to run ingestion, dbt models and dbt tests against the local database.

## Data model

| Layer | Models / tables | Purpose |
|---|---|---|
| Raw | `raw.customers`, `raw.products`, `raw.orders` | Source-shaped input |
| Staging | `stg_customers`, `stg_products`, `stg_orders` | Type casting and standardization |
| Dimensions | `dim_customers`, `dim_products` | Descriptive entities |
| Fact | `fct_orders` | Order-grain fact with sales amount |
| Mart | `mart_daily_sales` | Daily completed-order KPIs |

The current model assumes one row per `order_id`. If source data later contains multiple lines per order, change the fact grain and use a composite order-line key.

## Data quality strategy

- Python validates required columns, nulls, duplicate identifiers, non-negative numeric values and date formats before loading.
- dbt schema tests validate unique and non-null identifiers, accepted order statuses, and customer/product relationships.
- The singular SQL test flags invalid order amounts, quantities and unit prices.
- GitHub Actions runs the Python unit tests and dbt project parsing on pushes and pull requests.

## Power BI dashboard

Follow [the Power BI setup guide](powerbi/README.md). It explains how to connect Power BI Desktop to `analytics.mart_daily_sales`, create KPI cards and charts, and validate report totals against PostgreSQL. DAX measures are in [powerbi/measures.dax](powerbi/measures.dax).

## Evidence screenshots

Capture real screenshots from your local environment and save them in [docs/screenshots](docs/screenshots/README.md). Recommended evidence includes the successful Airflow DAG, task logs, dbt test output, PostgreSQL mart query and Power BI report.

Do not add placeholder screenshots or claim that Power BI has been built until you have created and validated the PBIX locally.

## Security and production limitations

- `.env` is ignored by Git; commit only `.env.example`.
- The project uses synthetic data and local demo credentials.
- Do not expose Airflow or PostgreSQL publicly with demo settings.
- Production use needs proper secrets management, authentication, network restrictions, TLS, monitoring, backups, restore tests, and data-volume-specific design.
- The current ingestion uses table replacement for this small demo; production ingestion should use a deliberate incremental/upsert strategy and preserve audit history.

## Interview walkthrough

1. Explain the separation between raw and analytics layers.
2. Demonstrate Python validation and how invalid input is rejected.
3. Walk through Airflow task dependencies and retry behavior.
4. Explain dbt staging, dimensions, fact grain and the daily sales mart.
5. Run pytest and dbt tests; describe what each test protects.
6. Show the Power BI sales overview and reconcile its KPIs to PostgreSQL.
