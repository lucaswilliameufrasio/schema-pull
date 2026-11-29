#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/scripts/targets.sh"
cd "$root/recipes/node"

pull() {
  local dialect="$1"
  local url="$2"
  local name="$3"
  if skip_missing "$name"; then
    return 0
  fi
  local out="$root/samples/kysely/${name}.ts"
  mkdir -p "$root/samples/kysely"
  npx kysely-codegen --dialect "$dialect" --url "$url" --out-file "$out"
  grep -q "customers" "$out"
  echo "ok kysely $name"
}

pull postgres "postgres://schema:schema@127.0.0.1:55419/schema" pg-new
pull postgres "postgres://schema:schema@127.0.0.1:55415/schema" pg-old
pull mysql "mysql://schema:schema@127.0.0.1:53395/schema" mysql-new
pull mysql "mysql://schema:schema@127.0.0.1:53357/schema" mysql-old
pull mysql "mysql://schema:schema@127.0.0.1:53331/schema" maria-new
pull mysql "mysql://schema:schema@127.0.0.1:53311/schema" maria-old
# better-sqlite3 takes a filesystem path. A file: URL fails with SQLITE_CANTOPEN.
pull sqlite "${root}/engines/sqlite/app.db" sqlite
