# Monitoring lab: live dashboards

The [performance lab](performance.md) answers "which query was slow?" after the fact. Monitoring answers "what is the server doing **right now**, and how does that compare to an hour ago?". This is how production databases are watched.

```
MySQL servers ──> mysqld_exporter ──> Prometheus ──> Grafana
 (mysql, primary,   reads status       stores the       draws the
  replica)          counters           numbers every 5s dashboards
```

| Part | What it does | Where |
|---|---|---|
| **mysqld_exporter** | Logs into each MySQL server as a read-only `exporter` user and turns `SHOW GLOBAL STATUS`, `performance_schema` and replica status into metrics | internal only |
| **Prometheus** | Asks the exporter for metrics every 5 seconds and stores them as time series (kept 2 days) | http://localhost:9090 |
| **Grafana** | Dashboards on top of Prometheus | http://localhost:3001 |

```sh
make monitoring         # start it all (about 230 MB RAM); the dashboard is Grafana's home page
make workload           # 8 clients querying sakila for 60 s. Watch the graphs move
make workload c=20 t=120 db=sakila   # more clients, longer
```

You can view the dashboard without signing in. To edit it, sign in as `admin` / `Playground1` (set in `.env`).

## The dashboard: MySQL overview

Use the **Server** drop-down at the top to switch between `mysql`, `mysql-primary` and `mysql-replica`. The last two only have data while `make replication` is running.

| Section | Panels | What to look for |
|---|---|---|
| **Overview** | Status, uptime, queries/sec, connections, slow queries, buffer pool hit rate | The one-glance health check |
| **Traffic** | Queries/sec, commands by type, connections | `running` connections are the ones busy right now. Many running but few queries/sec means queries are slow or waiting |
| **Work done** | InnoDB rows/sec, full table scans, network | **Rows read far above rows returned** means missing indexes |
| **Hottest tables and statements** | Most-read tables, top statements by time | Which table and which query to fix first |
| **Memory** | Buffer pool pages, memory vs disk reads | Disk reads should be rare after the first few minutes |
| **Replication** | Replica lag, IO/SQL threads, primary vs replica writes | Lag should stay near 0, and both threads should be `RUNNING` |

## Exercises

### 1. See a workload

Run `make workload` and watch for about 30 seconds:
- *Queries per second* and *Connections* jump.
- *InnoDB rows per second → read* climbs into the hundreds of thousands. Compare that with how few rows the workload's queries return.
- *Most-read tables*: `sakila.rental` and `payment` lead.

### 2. Find the expensive query from the dashboard alone

Using only the *Top statements by time* table, which statement costs the most in total? Is it the slowest single query, or a fast one that runs very often? (Total time = calls × time per call.)

### 3. Fix it, and watch the graph change

The workload looks up customers by email, a full table scan:

```sql
USE sakila;
EXPLAIN SELECT * FROM customer WHERE email = 'MARY.SMITH@sakilacustomer.org';
```

Start `make workload t=180`. Halfway through, add an index:

```sql
CREATE INDEX idx_customer_email ON sakila.customer (email);
```

Watch *Full table scans per second* drop by about a sixth: each round of the workload goes from 6 full scans to 5. Why not to zero? Look at the other queries in `docker/monitoring/workload.sql`. `LIKE '%Robot%'` and whole-table aggregates can't use a normal index.

Afterwards: `DROP INDEX idx_customer_email ON sakila.customer;`

### 4. Watch replication lag happen

```sh
make replication            # if not already running
```

1. Pick `mysql-replica` in the Server drop-down and look at the *Replication* row.
2. On the replica, pause applying changes:

   ```sql
   STOP REPLICA SQL_THREAD;
   ```

   *SQL thread* turns red.
3. Write on the primary (`make shell s=mysql-primary`):

   ```sql
   INSERT INTO shop.orders (customer, amount) SELECT customer, amount FROM shop.orders;
   ```

   Run it a few times. *Primary vs replica writes* shows the primary writing while the replica isn't.
4. Run `START REPLICA SQL_THREAD;` and watch the replica catch up in a burst.

### 5. Ask Prometheus directly

Open http://localhost:9090 and try these queries in the expression box (switch to the **Graph** tab):

```
rate(mysql_global_status_queries[1m])
```

```
topk(5, sum by (schema, name) (rate(mysql_perf_schema_table_io_waits_total{operation="fetch"}[1m])))
```

```
mysql_global_status_threads_connected / mysql_global_variables_max_connections * 100
```

Most MySQL counters only ever go up (queries since startup, rows read since startup, …). `rate(...[1m])` turns them into "per second, averaged over the last minute", which is what almost every graph shows.

### 6. Build your own panel

Sign in, open the dashboard, then choose **Add → Visualization**. For example, graph `rate(mysql_global_status_created_tmp_disk_tables[1m])`: temporary tables that spilled to disk, often a sign of a big `GROUP BY` or `ORDER BY`. Use **Save as** to keep your version under a new name. The built-in dashboard is loaded from `docker/monitoring/grafana/dashboards/`, so edit that file to change it for good.

## Good to know

- **Restarting MySQL resets its counters** and empties `performance_schema`. The *Most-read tables* and *Top statements* panels stay empty until queries run, so run `make workload`.
- **The `exporter` user** is created by `make monitoring` (`docker/monitoring/exporter-user.sql`). It can only read status information, not change anything. If you start replication *after* monitoring, run `make monitoring` again to create the user on the primary. It reaches the replica through replication.
- **Disk:** Prometheus keeps 2 days of data (`PROMETHEUS_RETENTION` in `.env`).
- **Stop it** with `make down` (everything) or `docker compose stop grafana prometheus mysqld-exporter`.
