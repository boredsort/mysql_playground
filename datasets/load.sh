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
  # Fail loudly: a silently skipped dataset leaves a database that looks fine but isn't
  echo "load: ERROR: dataset '$name' has not been downloaded." >&2
  echo "load: Start through make (e.g. make up), which downloads first; or run: make fetch d=$name, then make reset" >&2
  exit 1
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
