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
  echo "load-pg: WARNING: '$name' has not been downloaded, skipping (run: make fetch d=$name)" >&2
  exit 0
fi

while read -r db file; do
  case "$db" in ''|\#*) continue ;; esac
  echo "load-pg: $name <- $file (in $db)"
  (cd "$dir/$(dirname "$file")" &&
    psql -v ON_ERROR_STOP=1 --quiet -U "${POSTGRES_USER:-postgres}" -d "$db" -f "$(basename "$file")" >/dev/null)
done < "$dir/load.list"
