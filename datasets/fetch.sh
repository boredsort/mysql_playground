#!/usr/bin/env bash
# Runs on the host. Downloads datasets into datasets/<name>/data/.
# Usage: datasets/fetch.sh sakila,world   (already-fetched datasets are skipped)
set -euo pipefail
cd "$(dirname "$0")"

for name in ${*//,/ }; do
  if [ ! -f "$name/load.list" ]; then
    echo "unknown dataset: $name (available: $(ls -d */ | tr -d / | tr '\n' ' '))" >&2
    exit 1
  fi
  [ -f "$name/fetch.sh" ] || continue   # stored in the repo, nothing to download
  [ -f "$name/data/.done" ] && continue

  echo "fetching $name..."
  rm -rf "$name/data"
  mkdir -p "$name/data"
  if ! (cd "$name/data" && bash ../fetch.sh); then
    rm -rf "$name/data"
    echo "failed to fetch $name" >&2
    exit 1
  fi
  touch "$name/data/.done"
done
