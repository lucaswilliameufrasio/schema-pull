#!/usr/bin/env bash
# Load the shared fixture into every database that becomes healthy.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
compose=(docker compose -f engines/compose.yaml)

if [[ -x /usr/bin/sqlite3 ]]; then
  sqlite3_bin=/usr/bin/sqlite3
else
  sqlite3_bin="$(command -v sqlite3)"
fi

"${compose[@]}" up -d

wait_for() {
  local service="$1"
  local attempt
  local cid
  local status
  for attempt in $(seq 1 60); do
    cid="$("${compose[@]}" ps -q "$service" 2>/dev/null || true)"
    if [[ -z "$cid" ]]; then
      sleep 2
      continue
    fi
    status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$cid")"
    if [[ "$status" == "healthy" ]]; then
      return 0
    fi
    if [[ "$status" == "unhealthy" || "$status" == "exited" || "$status" == "dead" ]]; then
      return 1
    fi
    sleep 2
  done
  return 1
}

load_psql() {
  local service="$1"
  "${compose[@]}" exec -T "$service" psql -v ON_ERROR_STOP=1 -U schema -d schema < engines/sql/postgres.sql
  local tables
  tables="$("${compose[@]}" exec -T "$service" psql -At -U schema -d schema -c "SELECT tablename FROM pg_tables WHERE schemaname = 'public' ORDER BY 1")"
  if [[ "$tables" != *customers* || "$tables" != *orders* ]]; then
    echo "missing tables on $service: $tables" >&2
    return 1
  fi
}

load_mysql() {
  local service="$1"
  local client="$2"
  "${compose[@]}" exec -T "$service" "$client" -uschema -pschema schema < engines/sql/mysql.sql
  local tables
  tables="$("${compose[@]}" exec -T "$service" "$client" -N -uschema -pschema schema -e "SHOW TABLES")"
  if [[ "$tables" != *customers* || "$tables" != *orders* ]]; then
    echo "missing tables on $service: $tables" >&2
    return 1
  fi
}

load_named() {
  local service="$1"
  local kind="$2"
  local client="${3:-mysql}"
  if ! wait_for "$service"; then
    echo "fail $service"
    return 1
  fi
  if [[ "$kind" == "postgres" ]]; then
    if ! load_psql "$service"; then
      echo "fail $service"
      return 1
    fi
  else
    if ! load_mysql "$service" "$client"; then
      echo "fail $service"
      return 1
    fi
  fi
  echo "ok $service"
}

mkdir -p engines/status
: > engines/status/loaded
: > engines/status/failed

record() {
  local service="$1"
  local required="$2"
  local kind="$3"
  local client="${4:-mysql}"
  if load_named "$service" "$kind" "$client"; then
    echo "$service" >> engines/status/loaded
  else
    echo "$service" >> engines/status/failed
    if [[ "$required" == "required" ]]; then
      return 1
    fi
  fi
}

required_failures=0
record pg-new required postgres || required_failures=$((required_failures + 1))
record pg-old optional postgres || true
record mysql-new required mysql || required_failures=$((required_failures + 1))
record mysql-old optional mysql || true
record maria-new required mysql mariadb || required_failures=$((required_failures + 1))
record maria-old optional mysql mariadb || true

mkdir -p engines/sqlite
rm -f engines/sqlite/app.db
"$sqlite3_bin" engines/sqlite/app.db < engines/sql/sqlite.sql
echo "ok sqlite $($sqlite3_bin -version | awk '{print $1}')"
echo "sqlite" >> engines/status/loaded

if [[ "$required_failures" -gt 0 ]]; then
  echo "a current database failed to load"
  exit 1
fi
