# Replication lab

Two extra MySQL servers, separate from the main `mysql` one:

| Server | Port | Role |
|---|---|---|
| `mysql-primary` | `localhost:3310` | Takes all writes and records them in its **binary log** |
| `mysql-replica` | `localhost:3311` | Copies the primary's binary log and replays it. **Read-only** |

They use **GTIDs** (global transaction IDs): every transaction gets an ID like `uuid:42`, so the replica always knows exactly which ones it has already applied.

```sh
make replication                     # start the pair (sets up replication on first run)
make replication-status              # is the replica connected and caught up?
make shell s=mysql-primary db=shop   # shell on the primary
make shell s=mysql-replica db=shop   # shell on the replica
```

In CloudBeaver: **Labs → Replication primary / Replication replica**.

The primary starts with a small `shop.orders` table to play with. If you break something badly, `make replication-reset` rebuilds both servers from scratch.

## 1. Writes flow from primary to replica

On the **primary**:

```sql
INSERT INTO shop.orders (customer, amount) VALUES ('Margaret', 99.00);
```

On the **replica**, it's already there:

```sql
SELECT * FROM shop.orders;
```

Schema changes replicate too. On the **primary**:

```sql
ALTER TABLE shop.orders ADD COLUMN note VARCHAR(100);
CREATE TABLE shop.customers (name VARCHAR(50) PRIMARY KEY);
```

Then `SHOW TABLES FROM shop;` on the replica.

## 2. The replica refuses writes

On the **replica**:

```sql
INSERT INTO shop.orders (customer, amount) VALUES ('Sneaky', 1.00);
-- ERROR 1290: The MySQL server is running with the --super-read-only option
```

If the replica accepted writes, it would drift away from the primary, and replication could later fail on conflicting rows.

## 3. Watching replication

On the **replica**, `SHOW REPLICA STATUS\G` gives the full picture. The most important lines:

| Field | Healthy value |
|---|---|
| `Replica_IO_Running` | `Yes`: connected, downloading the binary log |
| `Replica_SQL_Running` | `Yes`: applying what it downloaded |
| `Seconds_Behind_Source` | `0`, or small |
| `Last_IO_Error`, `Last_SQL_Error` | empty |
| `Retrieved_Gtid_Set` / `Executed_Gtid_Set` | Downloaded vs applied transactions |

Compare the GTIDs on both servers. When they match, the replica is fully caught up:

```sql
SELECT @@server_id, @@gtid_executed;
```

On the **primary**, see the binary log itself:

```sql
SHOW BINARY LOGS;
SHOW BINLOG EVENTS IN 'binlog.000002' LIMIT 10;   -- use a file name from SHOW BINARY LOGS
```

## 4. Lag: pause the replica

On the **replica**, stop *applying* changes, while it keeps downloading them:

```sql
STOP REPLICA SQL_THREAD;
```

On the **primary**, write some rows:

```sql
INSERT INTO shop.orders (customer, amount) VALUES ('Lag 1', 1), ('Lag 2', 2), ('Lag 3', 3);
```

On the **replica**, the rows aren't there yet. `Retrieved_Gtid_Set` is ahead of `Executed_Gtid_Set`:

```sql
SELECT COUNT(*) FROM shop.orders;
SHOW REPLICA STATUS\G
```

Resume, and the replica catches up straight away:

```sql
START REPLICA SQL_THREAD;
SELECT COUNT(*) FROM shop.orders;
```

This is the classic **read-after-write** problem. An app that writes to the primary and immediately reads from a lagging replica sees old data.

## 5. Replica offline

```sh
docker compose stop mysql-replica
```

Write on the primary while the replica is down, then bring it back:

```sh
docker compose start mysql-replica
make replication-status
```

The replica reconnects by itself and fetches everything it missed. GTIDs tell it where to resume.

## 6. Failover: promote the replica

Pretend the primary has died:

```sh
docker compose stop mysql-primary
make replication-status        # Replica_IO_Running: Connecting (it keeps retrying)
```

Promote the replica, on the **replica**:

```sql
STOP REPLICA;
RESET REPLICA ALL;                     -- forget the old primary
SET PERSIST super_read_only = OFF;
SET PERSIST read_only = OFF;
INSERT INTO shop.orders (customer, amount) VALUES ('After failover', 10);
```

It now accepts writes and is the new primary. In production, the apps would then be pointed at it, and the old primary rebuilt as a replica.

When you're done: `make replication-reset`.

## Try it

1. Run a big `UPDATE` on the primary (e.g. `UPDATE shop.orders SET amount = amount * 1.1`) while the replica's SQL thread is stopped. Then start it and watch `Seconds_Behind_Source`.
2. On the primary, run `SET sql_log_bin = 0;`, insert a row, then `SET sql_log_bin = 1;`. Is the row on the replica? Why could this be dangerous?
3. After a failover, how could you make the old primary a replica of the new one? (Hint: `CHANGE REPLICATION SOURCE TO … SOURCE_AUTO_POSITION = 1`.)
