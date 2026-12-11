set -euo pipefail
curl -fsSL --retry 3 --retry-all-errors https://downloads.mysql.com/docs/sakila-db.tar.gz \
  | tar -xzf - --strip-components=1 sakila-db/sakila-schema.sql sakila-db/sakila-data.sql
