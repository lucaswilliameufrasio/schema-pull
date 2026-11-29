#!/usr/bin/env bash
# Run every generator against the databases load.sh marked as loaded.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export PATH="${HOME}/.cargo/bin:$(go env GOPATH)/bin:${PATH}"

failures=0
run() {
  local name="$1"
  shift
  echo "== $name =="
  if "$@"; then
    echo "done $name"
  else
    echo "FAIL $name"
    failures=$((failures + 1))
  fi
}

run drizzle "$root/scripts/pull-drizzle.sh"
run kysely "$root/scripts/pull-kysely.sh"
run seaorm "$root/scripts/pull-seaorm.sh"
run diesel "$root/scripts/pull-diesel.sh"
run jet "$root/scripts/pull-jet.sh"
run elixir "$root/scripts/pull-elixir.sh"

for target in pg-new mysql-new maria-new sqlite; do
  echo "== laravel $target =="
  set +e
  "$root/scripts/pull-laravel.sh" "$target"
  status=$?
  set -e
  if [[ "$status" -eq 0 ]] && grep -R -q -e "customers" -e "class Customer" "$root/samples/laravel/$target" 2>/dev/null; then
    echo "done laravel $target"
  elif [[ "$status" -eq 0 ]]; then
    echo "unsupported laravel $target"
  else
    echo "FAIL laravel $target"
    failures=$((failures + 1))
  fi
done

if [[ "$failures" -gt 0 ]]; then
  echo "$failures pull script(s) failed"
  exit 1
fi
