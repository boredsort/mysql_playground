set -euo pipefail
curl -fsSL --retry 3 --retry-all-errors -o Chinook_MySql.sql \
  https://github.com/lerocha/chinook-database/releases/download/v1.4.5/Chinook_MySql.sql
