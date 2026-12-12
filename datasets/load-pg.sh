#!/usr/bin/env bash
# Runs inside the postgres container. Loads one pg-* dataset: each line of
# load.list is "<database> <file>".
# Usage: bash /datasets/load-pg.sh pg-pagila
set -euo pipefail

name="$1"
dir="/datasets/$name"

if [ ! -f "$dir/load.list" ]; then
  echo "load-pg: unknown dataset '$name'" >&2
  exit 1
fi
if [ -f "$dir/fetch.sh" ] && [ ! -f "$dir/data/.done" ]; then
  # Fail loudly: a silently skipped dataset leaves a database that looks fine but isn't
  echo "load-pg: ERROR: dataset '$name' has not been downloaded." >&2
  echo "load-pg: Start through make (e.g. make up), which downloads first; or run: make fetch d=$name, then make reset" >&2
  exit 1
fi

while read -r db file; do
  case "$db" in ''|\#*) continue ;; esac
  echo "load-pg: $name <- $file (in $db)"
  (cd "$dir/$(dirname "$file")" &&
    psql -v ON_ERROR_STOP=1 --quiet -U "${POSTGRES_USER:-postgres}" -d "$db" -f "$(basename "$file")" >/dev/null)
done < "$dir/load.list"
