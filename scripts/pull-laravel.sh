#!/usr/bin/env bash
# Build a throwaway Laravel app and run Reliese against one loaded database.
# The Laravel tree stays in tmp/ and is not part of the repository.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/scripts/targets.sh"
app="$root/tmp/laravel"
name="${1:-}"

if [[ -z "$name" ]]; then
  echo "usage: scripts/pull-laravel.sh pg-new|mysql-new|maria-new|sqlite" >&2
  exit 2
fi

if skip_missing "$name"; then
  exit 0
fi

mkdir -p "$root/tmp"

image=schema-pull-php:local
if ! docker image inspect "$image" >/dev/null 2>&1; then
  docker build -t "$image" "$root/recipes/laravel"
fi

if [[ ! -f "$app/artisan" ]]; then
  docker run --rm \
    --entrypoint composer \
    -v "$root/tmp:/work" \
    -w /work \
    "$image" \
    create-project laravel/laravel laravel --no-interaction --prefer-dist
  docker run --rm \
    --entrypoint composer \
    -v "$app:/app" \
    -w /app \
    "$image" \
    require reliese/laravel:1.4.0 --dev --no-interaction
fi

# Reliese does not merge its default config. Without config/models.php the
# output path is empty and code:models fails with "mkdir(): Invalid path".
if [[ ! -f "$app/config/models.php" ]]; then
  docker run --rm \
    --entrypoint php \
    -v "$app:/app" \
    -w /app \
    "$image" \
    artisan vendor:publish --tag=reliese-models --no-interaction
fi

case "$name" in
  pg-new)
    connection=pgsql
    host=pg-new
    port=5432
    database=schema
    ;;
  pg-old)
    connection=pgsql
    host=pg-old
    port=5432
    database=schema
    ;;
  mysql-new)
    connection=mysql
    host=mysql-new
    port=3306
    database=schema
    ;;
  mysql-old)
    connection=mysql
    host=mysql-old
    port=3306
    database=schema
    ;;
  maria-new)
    connection=mariadb
    host=maria-new
    port=3306
    database=schema
    ;;
  maria-old)
    connection=mariadb
    host=maria-old
    port=3306
    database=schema
    ;;
  sqlite)
    connection=sqlite
    host=127.0.0.1
    port=0
    database=/app/database/schema.sqlite
    cp "$root/engines/sqlite/app.db" "$app/database/schema.sqlite"
    ;;
  *)
    echo "unknown target $name" >&2
    exit 2
    ;;
esac

out="$root/samples/laravel/$name"
rm -rf "$out"
mkdir -p "$out"

log="$root/tmp/laravel-${name}.log"
set +e
docker run --rm \
  --network schema-pull_default \
  --entrypoint php \
  -v "$app:/app" \
  -w /app \
  -e DB_CONNECTION="$connection" \
  -e DB_HOST="$host" \
  -e DB_PORT="$port" \
  -e DB_DATABASE="$database" \
  -e DB_USERNAME=schema \
  -e DB_PASSWORD=schema \
  "$image" \
  artisan code:models --connection="$connection" >"$log" 2>&1
status=$?
set -e

if [[ "$status" -ne 0 ]]; then
  cat "$log"
  if [[ "$name" == sqlite ]] && grep -q 'getDoctrineConnection' "$log"; then
    rm -rf "$out"
    echo "unsupported laravel sqlite: Reliese 1.4.0 calls SQLiteConnection::getDoctrineConnection, which Laravel 13 removed"
    exit 0
  fi
  exit "$status"
fi

cp -a "$app/app/Models/." "$out/"
# The Laravel skeleton ships User.php. Reliese leaves that file in place.
rm -f "$out/User.php"
grep -R -q -e "customers" -e "class Customer" "$out"
echo "ok laravel $name"
