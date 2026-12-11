#!/usr/bin/env bash
# Runs on the host after Metabase is healthy (called by `make metabase`).
#  - First run: creates the admin account (skips Metabase's setup wizard).
#  - Every run: adds any MySQL database that Metabase doesn't have yet, so new
#    ones (e.g. shop_big from `make datagen`) show up after `make metabase`.
# Needs curl and python3 on the host.
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -f .env ] && set -a && . ./.env && set +a

URL="http://localhost:${METABASE_PORT:-3000}"
EMAIL="${METABASE_EMAIL:-admin@example.com}"
PASSWORD="${METABASE_PASSWORD:-Playground1}"
MYSQL_PASSWORD="${MYSQL_ROOT_PASSWORD:-example}"

json() { python3 -c "import json,sys; d=json.load(sys.stdin); print($1)"; }
api() {  # api METHOD PATH [JSON]
  curl -fsS -X "$1" "$URL$2" -H 'Content-Type: application/json' \
    ${SESSION:+-H "X-Metabase-Session: $SESSION"} ${3:+-d "$3"}
}

props=$(api GET /api/session/properties)
if [ "$(json "d['has-user-setup']" <<<"$props")" = "False" ]; then
  token=$(json "d['setup-token']" <<<"$props")
  api POST /api/setup "$(python3 - "$token" "$EMAIL" "$PASSWORD" <<'PY'
import json, sys
token, email, password = sys.argv[1:]
print(json.dumps({
    "token": token,
    "user": {"email": email, "password": password, "first_name": "Playground", "last_name": "Admin",
             "site_name": "MySQL Playground"},
    "prefs": {"site_name": "MySQL Playground", "site_locale": "en", "allow_tracking": False},
}))
PY
)" >/dev/null
  echo "metabase: created admin $EMAIL"
fi

SESSION=$(api POST /api/session "{\"username\": \"$EMAIL\", \"password\": \"$PASSWORD\"}" | json "d['id']")

existing=$(api GET /api/database | json "'\n'.join(db['details'].get('dbname', '') for db in d['data'])")
wanted=$(docker compose exec -T mysql sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -N -e "SHOW DATABASES"' \
  | grep -v -x -E 'information_schema|mysql|performance_schema|sys')

for db in $wanted; do
  grep -q -x -F "$db" <<<"$existing" && continue
  api POST /api/database "$(python3 - "$db" "$MYSQL_PASSWORD" <<'PY'
import json, sys
db, password = sys.argv[1:]
print(json.dumps({
    "engine": "mysql", "name": db, "is_full_sync": True,
    "details": {"host": "mysql", "port": 3306, "dbname": db, "user": "root", "password": password,
                "ssl": False, "additional-options": "allowPublicKeyRetrieval=true"},
}))
PY
)" >/dev/null
  echo "metabase: added database $db"
done

echo
echo "  Metabase: $URL  (login $EMAIL / $PASSWORD)"
