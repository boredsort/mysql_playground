set -euo pipefail
curl -fsSL --retry 3 --retry-all-errors https://downloads.mysql.com/docs/world-db.tar.gz \
  | tar -xzf - --strip-components=1 world-db/world.sql
