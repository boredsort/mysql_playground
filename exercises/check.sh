#!/usr/bin/env bash
# Runs inside the mysql container. Compares the results of your answers with
# the reference solutions in solutions/.
# Usage: bash /exercises/check.sh [filter]   e.g. 01-basics or 01-basics/03
set -uo pipefail
cd /exercises

filter="${1:-}"
green=$'\e[32m' red=$'\e[31m' dim=$'\e[2m' bold=$'\e[1m' reset=$'\e[0m'

# Runs SQL from stdin in a database. Prints tab-separated rows, header first.
run_sql() {
  MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot --batch --database="$1" 2>&1
}

mapfile -t files < <(find . -path ./solutions -prune -o -name '*.sql' -print | sed 's|^\./||' | sort | grep -F -- "$filter")
if [ ${#files[@]} -eq 0 ]; then
  echo "No exercise matches '$filter'. Exercises look like: 01-basics/01-gold-customers"
  exit 1
fi
verbose=$([ ${#files[@]} -eq 1 ] && echo 1 || echo 0)

passed=0 failed=0 todo=0
for f in "${files[@]}"; do
  id="${f%.sql}"
  db=$(sed -n 's/^-- Database: *//p' "$f" | head -1)
  ordered=$(sed -n 's/^-- Order matters: *//p' "$f" | head -1)

  # Not attempted = nothing besides comments and blank lines
  if ! grep -v -E '^\s*(--.*)?$' "$f" >/dev/null; then
    todo=$((todo + 1))
    echo "  ${dim}·  $id  (not attempted)${reset}"
    [ "$verbose" = 1 ] && { echo; sed -n '5,/^-- Write/p' "$f" | sed '$d'; }
    continue
  fi

  # A broken reference must never be compared: its error text would become the "expected" result
  if ! expected=$(run_sql "$db" < "solutions/$f"); then
    failed=$((failed + 1))
    echo "  ${red}✘  $id${reset}  can't check: the reference solution itself failed"
    echo "       (is database '$db' loaded? see: make datasets)"
    echo "$expected" | sed 's/^/       /'
    continue
  fi
  if ! got=$(run_sql "$db" < "$f"); then
    failed=$((failed + 1))
    echo "  ${red}✘  $id${reset}  SQL error:"
    echo "$got" | sed 's/^/       /'
    continue
  fi

  # Column names may differ (aliases are up to you); compare count + rows
  exp_cols=$(head -1 <<<"$expected" | awk -F'\t' '{print NF}')
  got_cols=$(head -1 <<<"$got" | awk -F'\t' '{print NF}')
  exp_rows=$(tail -n +2 <<<"$expected")
  got_rows=$(tail -n +2 <<<"$got")
  if [ "$ordered" != yes ]; then
    exp_rows=$(sort <<<"$exp_rows")
    got_rows=$(sort <<<"$got_rows")
  fi
  count() { [ -z "$1" ] && echo 0 || wc -l <<<"$1"; }

  if [ "$exp_cols" = "$got_cols" ] && [ "$exp_rows" = "$got_rows" ]; then
    passed=$((passed + 1))
    echo "  ${green}✔  $id${reset}"
    continue
  fi

  failed=$((failed + 1))
  echo "  ${red}✘  $id${reset}"
  if [ "$exp_cols" != "$got_cols" ]; then
    echo "       expected $exp_cols columns, got $got_cols"
  elif [ "$(count "$exp_rows")" != "$(count "$got_rows")" ]; then
    echo "       expected $(count "$exp_rows") rows, got $(count "$got_rows")"
  elif [ "$ordered" = yes ] && [ "$(sort <<<"$exp_rows")" = "$(sort <<<"$got_rows")" ]; then
    echo "       right rows, wrong order"
  else
    echo "       same number of rows, but some values differ"
  fi
  if [ "$verbose" = 1 ]; then
    echo
    echo "  ${bold}Your result${reset} (first 10 rows):"
    MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot --table --database="$db" < "$f" 2>&1 | head -14 | sed 's/^/    /'
    echo "  ${bold}Rows you have that the solution doesn't${reset} (first 5):"
    comm -23 <(sort <<<"$got_rows") <(sort <<<"$exp_rows") | head -5 | sed 's/^/    /'
    echo "  ${bold}Rows the solution has that you don't${reset} (first 5):"
    comm -13 <(sort <<<"$got_rows") <(sort <<<"$exp_rows") | head -5 | sed 's/^/    /'
  fi
done

echo
echo "  ${bold}$passed passed${reset}, $failed failed, $todo not attempted  (of ${#files[@]})"
[ "$failed" -eq 0 ]
