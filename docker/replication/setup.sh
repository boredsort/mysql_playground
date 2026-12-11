#!/usr/bin/env bash
# Points mysql-replica at mysql-primary using GTID auto-positioning.
# Safe to run again: does nothing if the replica is already configured.
set -euo pipefail
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"

if [ -n "$(mysql -h mysql-replica -uroot -N -e 'SHOW REPLICA STATUS')" ]; then
  echo "replication-setup: replica already configured"
  exit 0
fi

mysql -h mysql-replica -uroot <<SQL
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST = 'mysql-primary',
  SOURCE_USER = 'repl',
  SOURCE_PASSWORD = 'repl',
  SOURCE_AUTO_POSITION = 1,
  GET_SOURCE_PUBLIC_KEY = 1;
START REPLICA;
-- Replicas must not take writes of their own; PERSIST keeps it after restarts
SET PERSIST super_read_only = ON;
SQL
echo "replication-setup: replica started"
