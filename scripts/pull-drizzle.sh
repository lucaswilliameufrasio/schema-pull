#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/scripts/targets.sh"
cd "$root/recipes/node"

# drizzle-kit 0.31.11 omits tinyint and, on MariaDB, bigint from the import.
# It also writes .default('NULL') for nullable MariaDB columns that have no default.
fix_mysql_tinyint_import() {
  python3 - "$1" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
for path in root.rglob("schema.ts"):
    text = path.read_text()
    if 'drizzle-orm/mysql-core' not in text:
        continue
    def add(match):
        names = [part.strip() for part in match.group(1).split(",") if part.strip()]
        for extra in ("tinyint", "bigint"):
            if extra + "(" in text and extra not in names:
                names.append(extra)
        return 'import { ' + ", ".join(names) + ' } from "drizzle-orm/mysql-core"'
    new, count = re.subn(
        r'import \{([^}]+)\} from "drizzle-orm/mysql-core"',
        add,
        text,
        count=1,
    )
    if count:
        text = new
    text2 = text.replace(".default('NULL')", "")
    if text2 != path.read_text():
        path.write_text(text2)
PY
}

pull() {
  local dialect="$1"
  local url="$2"
  local name="$3"
  if skip_missing "$name"; then
    return 0
  fi
  local out="$root/samples/drizzle/$name"
  rm -rf "$out"
  if ! SCHEMA_PULL_DIALECT="$dialect" \
    DATABASE_URL="$url" \
    SCHEMA_PULL_OUT="$out" \
    npx drizzle-kit pull --config drizzle.config.ts; then
    rm -rf "$out"
    if [[ "$name" == "mysql-old" ]]; then
      echo "unsupported drizzle mysql-old: drizzle-kit 0.31.11 queries information_schema.check_constraints, which MySQL 5.7 does not have"
      return 0
    fi
    return 1
  fi
  fix_mysql_tinyint_import "$out"
  grep -R -q "customers" "$out"
  echo "ok drizzle $name"
}

sqlite_url="file:${root}/engines/sqlite/app.db"

pull postgresql "postgres://schema:schema@127.0.0.1:55419/schema" pg-new
pull postgresql "postgres://schema:schema@127.0.0.1:55415/schema" pg-old
pull mysql "mysql://schema:schema@127.0.0.1:53395/schema" mysql-new
pull mysql "mysql://schema:schema@127.0.0.1:53357/schema" mysql-old
pull mysql "mysql://schema:schema@127.0.0.1:53331/schema" maria-new
pull mysql "mysql://schema:schema@127.0.0.1:53311/schema" maria-old
pull sqlite "$sqlite_url" sqlite
