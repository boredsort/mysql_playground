#!/usr/bin/env bash
# Runs in a throwaway mysql container (`make workload`). Starts CLIENTS
# parallel connections that loop over workload.sql for SECONDS seconds.
set -uo pipefail
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
clients="${CLIENTS:-8}" seconds="${SECONDS_TO_RUN:-60}" db="${WORKLOAD_DB:-sakila}"
end=$(( $(date +%s) + seconds ))

echo "workload: $clients clients on '$db' for ${seconds}s. Watch http://localhost:3001"
for c in $(seq "$clients"); do
  (
    n=0
    while [ "$(date +%s)" -lt "$end" ]; do
      mysql -h mysql -uroot "$db" < /workload/workload.sql > /dev/null || exit 1
      n=$((n + 1))
    done
    echo "  client $c: ran the query set $n times"
  ) &
done
wait
echo "workload: done"
