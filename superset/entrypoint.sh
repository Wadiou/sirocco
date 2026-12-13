#!/bin/sh
# First start: create the admin user and import the dashboard. Later starts only serve.
set -e

superset db upgrade
superset fab create-admin --username "$SUPERSET_ADMIN_USER" --password "$SUPERSET_ADMIN_PASSWORD" \
  --firstname Admin --lastname User --email admin@localhost || true
superset init

if [ ! -f /app/superset_home/dashboard-imported ]; then
  /app/import-dashboard.sh
  touch /app/superset_home/dashboard-imported
fi

exec gunicorn --bind 0.0.0.0:8088 --workers 2 --timeout 120 "superset.app:create_app()"
