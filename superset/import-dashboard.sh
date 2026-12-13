#!/bin/sh
# Zip the dashboard files and import them, overwriting the dashboard in Superset.
set -e
cd /app
python -c "import shutil; shutil.make_archive('/tmp/dashboard', 'zip', '/app', 'dashboard')"
superset import-dashboards -p /tmp/dashboard.zip -u "$SUPERSET_ADMIN_USER"
