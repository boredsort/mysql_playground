#!/usr/bin/env bash
# Runs in a throwaway mysql container (`make workload`). Starts CLIENTS
# parallel connections that loop over workload.sql for SECONDS seconds.
# The queries use the sakila schema. Exits non-zero if any client fails.
set -uo pipefail
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
clients="${CLIENTS:-8}" seconds="${SECONDS_TO_RUN:-60}"
end=$(( $(date +%s) + seconds ))

echo "workload: $clients clients on sakila for ${seconds}s. Watch http://localhost:3001"
pids=()
for c in $(seq "$clients"); do
  (
    n=0
    while [ "$(date +%s)" -lt "$end" ]; do
      if ! mysql -h mysql -uroot sakila < /workload/workload.sql > /dev/null; then
        echo "  client $c: FAILED after $n rounds" >&2
        exit 1
      fi
      n=$((n + 1))
    done
    echo "  client $c: ran the query set $n times"
  ) &
  pids+=($!)
done

# A bare `wait` always returns 0, so wait for each client and count failures
failed=0
for pid in "${pids[@]}"; do
  wait "$pid" || failed=$((failed + 1))
done

if [ "$failed" -gt 0 ]; then
  echo "workload: $failed of $clients clients failed (is the sakila dataset loaded? see: make datasets)" >&2
  exit 1
fi
echo "workload: done"
