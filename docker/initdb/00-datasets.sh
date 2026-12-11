# Sourced by the MySQL image's entrypoint on first start (empty data volume).
# Loads every dataset named in $DATASETS (comma separated).
for name in ${DATASETS//,/ }; do
  bash /datasets/load.sh "$name"
done
