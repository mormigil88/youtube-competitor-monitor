#!/usr/bin/env bash
set -euo pipefail
: "${DB_POSTGRESDB_HOST:?}"
: "${DB_POSTGRESDB_USER:?}"
: "${DB_POSTGRESDB_PASSWORD:?}"
: "${DB_POSTGRESDB_DATABASE:?}"
for f in /app/sql/*.sql; do
  echo "Applying $f" >&2
  PGPASSWORD="$DB_POSTGRESDB_PASSWORD" psql -v ON_ERROR_STOP=1 -h "$DB_POSTGRESDB_HOST" -U "$DB_POSTGRESDB_USER" -d "$DB_POSTGRESDB_DATABASE" -f "$f"
done
