# Data warehouse architecture

## End-to-end flow

```mermaid
flowchart TD
    CSV[customers.csv / products.csv / orders.csv] --> INGEST[Python ingestion and data-contract validation]
    INGEST --> RAW[(PostgreSQL raw schema)]
    RAW --> STG[dbt staging views]
    STG --> DIM[Customer and product dimensions]
    STG --> FACT[Order fact table]
    DIM --> FACT
    FACT --> MART[Daily sales mart]
    MART --> BI[Power BI / SQL reporting]
    AIRFLOW[Apache Airflow] --> INGEST
    AIRFLOW --> DBTRUN[dbt run]
    DBTRUN --> STG
    DBTRUN --> DIM
    DBTRUN --> FACT
    DBTRUN --> MART
    AIRFLOW --> DBTTEST[dbt test]
    DBTTEST --> QUALITY[Uniqueness, not-null, relationships, accepted values, SQL assertions]
```

## Layers

| Layer | Objects | Responsibility |
|---|---|---|
| Source | `data/*.csv` | Small synthetic retail datasets |
| Ingestion | `src/ingest.py` | Validate columns, nulls, keys, numeric values and dates; load raw tables |
| Raw | `raw.customers`, `raw.products`, `raw.orders` | Preserve source-shaped records |
| Staging | `analytics.stg_*` | Cast types and standardize text |
| Dimensions | `analytics.dim_customers`, `analytics.dim_products` | Descriptive customer and product attributes |
| Fact | `analytics.fct_orders` | One row per order, with customer/product context and sales amount |
| Mart | `analytics.mart_daily_sales` | Daily completed-order KPIs for reporting |

## Orchestration

The `warehouse_pipeline` Airflow DAG runs these tasks in order:

1. `ingest_csv_to_raw`
2. `dbt_run`
3. `dbt_test`

The DAG is configured for a daily schedule and disables historical catchup. It can also be triggered manually from the Airflow UI.

## Data quality

- Python ingestion checks required columns, nulls, duplicate business keys, numeric values and date parsing.
- dbt generic tests check uniqueness, not-null constraints, accepted order statuses and referential integrity.
- The singular SQL test returns failing order records if a sales amount is negative, quantity is not positive, or unit price is negative.

## Design assumptions and limitations

- The sample data is synthetic and deliberately small.
- The current fact grain is one row per `order_id`. If the source evolves to multiple order lines, introduce an order-line key and update the fact grain and tests.
- The daily mart reports completed orders only. Returned and cancelled orders remain in the fact table but are excluded from completed-order KPIs.
- The local Compose stack is for learning and portfolio demonstration, not production deployment.
