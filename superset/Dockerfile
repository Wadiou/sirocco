FROM apache/superset:4.1.2

USER root
# the PostgreSQL driver is not in the official image
RUN pip install --no-cache-dir psycopg2-binary==2.9.10
COPY superset_config.py /app/pythonpath/superset_config.py
COPY entrypoint.sh import-dashboard.sh /app/
COPY dashboard /app/dashboard
RUN chmod +x /app/entrypoint.sh /app/import-dashboard.sh

USER superset
ENTRYPOINT ["/app/entrypoint.sh"]
