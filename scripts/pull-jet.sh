#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/scripts/targets.sh"
export PATH="$(go env GOPATH)/bin:${PATH}"

pull() {
  local name="$1"
  if skip_missing "$name"; then
    return 0
  fi
  shift
  local out="$root/samples/jet/$name"
  rm -rf "$out"
  mkdir -p "$out"
  jet "$@" -path="$out"
  grep -R -q "customers" "$out"
  echo "ok jet $name"
}

pull pg-new -source=postgres -dsn="postgresql://schema:schema@127.0.0.1:55419/schema?sslmode=disable" -schema=public
pull pg-old -source=postgres -dsn="postgresql://schema:schema@127.0.0.1:55415/schema?sslmode=disable" -schema=public
pull mysql-new -source=mysql -dsn="schema:schema@tcp(127.0.0.1:53395)/schema"
pull mysql-old -source=mysql -dsn="schema:schema@tcp(127.0.0.1:53357)/schema"
pull maria-new -source=mariadb -dsn="schema:schema@tcp(127.0.0.1:53331)/schema"
pull maria-old -source=mariadb -dsn="schema:schema@tcp(127.0.0.1:53311)/schema"
pull sqlite -source=sqlite -dsn="file:${root}/engines/sqlite/app.db"
