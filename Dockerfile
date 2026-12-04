FROM apache/airflow:2.10.5-python3.11

USER airflow

# Keep Pandas/SQLAlchemy compatible with Airflow 2.10.5.
RUN pip install --no-cache-dir \
    pandas==2.1.4 \
    SQLAlchemy==1.4.54 \
    psycopg2-binary==2.9.10 \
    dbt-core==1.9.1 \
    dbt-postgres==1.9.0
