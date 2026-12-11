# Sourced by the postgres image's entrypoint on first start (empty data volume).
# Loads every dataset named in $PG_DATASETS (comma separated).
for name in ${PG_DATASETS//,/ }; do
  bash /datasets/load-pg.sh "$name"
done
