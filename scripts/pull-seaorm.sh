#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/scripts/targets.sh"
export PATH="${HOME}/.cargo/bin:${PATH}"

pull() {
  local url="$1"
  local name="$2"
  if skip_missing "$name"; then
    return 0
  fi
  shift 2
  local out="$root/samples/seaorm/$name"
  rm -rf "$out"
  sea-orm-cli generate entity --database-url "$url" --output-dir "$out" "$@"
  grep -R -q "customers" "$out"
  echo "ok seaorm $name"
}

pull "postgres://schema:schema@127.0.0.1:55419/schema" pg-new --database-schema public
pull "postgres://schema:schema@127.0.0.1:55415/schema" pg-old --database-schema public
pull "mysql://schema:schema@127.0.0.1:53395/schema" mysql-new
pull "mysql://schema:schema@127.0.0.1:53357/schema" mysql-old
pull "mysql://schema:schema@127.0.0.1:53331/schema" maria-new
pull "mysql://schema:schema@127.0.0.1:53311/schema" maria-old
pull "sqlite://${root}/engines/sqlite/app.db" sqlite
