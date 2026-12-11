set -euo pipefail
# datacharmer/test_db: ~300k employees, ~2.8M salary rows
curl -fsSL --retry 3 --retry-all-errors https://github.com/datacharmer/test_db/archive/refs/heads/master.tar.gz \
  | tar -xzf - --strip-components=1 --wildcards \
      'test_db-master/employees.sql' 'test_db-master/show_elapsed.sql' 'test_db-master/load_*.dump'
