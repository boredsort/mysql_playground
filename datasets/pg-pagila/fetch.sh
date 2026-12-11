set -euo pipefail
# Pagila: the PostgreSQL port of MySQL's Sakila.
# Pinned: newer releases need PostgreSQL 18 + the pgvector extension.
base=https://raw.githubusercontent.com/devrimgunduz/pagila/pagila-v3.1.0
curl -fsSL --retry 3 --retry-all-errors -o pagila-schema.sql "$base/pagila-schema.sql"
curl -fsSL --retry 3 --retry-all-errors -o pagila-data.sql   "$base/pagila-data.sql"
