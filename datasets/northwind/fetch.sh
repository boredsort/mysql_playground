set -euo pipefail
base=https://raw.githubusercontent.com/dalers/mywind/master
curl -fsSL --retry 3 --retry-all-errors -o northwind.sql      "$base/northwind.sql"
curl -fsSL --retry 3 --retry-all-errors -o northwind-data.sql "$base/northwind-data.sql"
