#!/usr/bin/env bash
# Points mysql-replica at mysql-primary using GTID auto-positioning, then
# checks that replication actually works (both threads running).
# Safe to run again: configuration is skipped if it's already there, but the
# health check always runs, so a configured-but-broken replica fails loudly.
set -euo pipefail
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"

replica() { mysql -h mysql-replica -uroot "$@"; }
field() { replica -e 'SHOW REPLICA STATUS\G' | sed -n "s/^ *$1: //p"; }

if [ -n "$(replica -N -e 'SHOW REPLICA STATUS')" ]; then
  echo "replication-setup: replica already configured"
else
  replica <<SQL
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-primary',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'repl',
  SOURCE_AUTO_POSITION = 1,
  SOURCE_CONNECT_RETRY = 5,
  GET_SOURCE_PUBLIC_KEY = 1;
START REPLICA;
-- Replicas must not take writes of their own; PERSIST keeps it after restarts
SET PERSIST super_read_only = ON;
SQL
  echo "replication-setup: replica configured"
fi

# If the replica started before the primary was ready, its IO thread sits in
# "Connecting" until the next retry (60 s by default). Reconnect right away.
# A thread that is "No" was stopped (maybe on purpose) and is only reported.
if [ "$(field Replica_IO_Running)" = Connecting ]; then
  replica -e 'STOP REPLICA IO_THREAD; START REPLICA IO_THREAD;'
fi

for _ in $(seq 30); do
  io=$(field Replica_IO_Running) sql=$(field Replica_SQL_Running)
  if [ "$io" = Yes ] && [ "$sql" = Yes ]; then
    echo "replication-setup: replication is running"
    exit 0
  fi
  sleep 1
done

echo "replication-setup: ERROR: replication is not healthy (IO thread: $io, SQL thread: $sql)" >&2
echo "  Last_IO_Error:  $(field Last_IO_Error)" >&2
echo "  Last_SQL_Error: $(field Last_SQL_Error)" >&2
echo "  If you broke it on purpose (labs/replication.md), rebuild with: make replication-reset" >&2
exit 1
