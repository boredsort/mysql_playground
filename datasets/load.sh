#!/usr/bin/env bash
# Runs inside the mysql container. Loads one dataset by running the SQL files
# listed in /datasets/<name>/load.list, in order.
# Usage: bash /datasets/load.sh sakila
set -euo pipefail

name="$1"
dir="/datasets/$name"

if [ ! -f "$dir/load.list" ]; then
  echo "load: unknown dataset '$name'" >&2
  exit 1
fi
if [ -f "$dir/fetch.sh" ] && [ ! -f "$dir/data/.done" ]; then
  echo "load: WARNING: '$name' has not been downloaded, skipping (run: make fetch d=$name)" >&2
  exit 0
fi

# MariaDB images ship `mariadb` and may not have `mysql`
client=$(command -v mysql || command -v mariadb)

while read -r file; do
  case "$file" in ''|\#*) continue ;; esac
  echo "load: $name <- $file"
  # cd so that files using `source other.dump` (employees) find their parts
  (cd "$dir/$(dirname "$file")" &&
    MYSQL_PWD="$MYSQL_ROOT_PASSWORD" "$client" -uroot --protocol=socket < "$(basename "$file")")
done < "$dir/load.list"
