# Exercises

20 exercises with an automatic checker. They follow the same topics as [examples/](../examples/README.md); try the matching example file first.

| Folder | Topic | Examples to read first |
|---|---|---|
| `01-basics/` | filtering, sorting, `CASE` | [01-basics](../examples/01-basics.md) |
| `02-joins/` | inner, outer and self joins | [02-joins](../examples/02-joins.md) |
| `03-aggregation/` | `GROUP BY`, `HAVING` | [03-aggregation](../examples/03-aggregation.md) |
| `04-subqueries/` | subqueries, `EXISTS`, recursive CTEs | [04-subqueries-ctes](../examples/04-subqueries-ctes.md) |
| `05-window-functions/` | `ROW_NUMBER`, `RANK`, `LAG`, running totals | [05-window-functions](../examples/05-window-functions.md) |

## How it works

1. **Open an exercise**, for example `01-basics/01-gold-customers.sql`. The header gives the question, the database to use, and whether row order matters.
2. **Work out your query** in CloudBeaver or `make shell`, wherever is comfortable.
3. **Paste the final query below the line** in the exercise file and save it.
4. **Check it:**

   ```sh
   make check x=01-basics/01     # one exercise: shows your rows vs the expected ones
   make check x=01-basics        # one topic
   make check                    # everything, with a score
   ```

| Result | Meaning |
|---|---|
| `✔` | Your result matches the solution's |
| `✘ expected 2 columns, got 1` | Select the columns the question asks for, no more and no fewer |
| `✘ expected 3 rows, got 5` | Your filter or join keeps too many or too few rows |
| `✘ right rows, wrong order` | Check the `ORDER BY` |
| `✘ … values differ` | The row count is right, but some values are wrong. Run the check on that one exercise to see which rows |
| `·` | Not attempted yet |

**The checker compares results, not query text.** Any query that returns the same rows passes. Column names don't matter (use any aliases you like), but column order does. Row order only counts when the header says `Order matters: yes`.

## Stuck?

```sh
make solution x=01-basics/01
```

This prints the reference solution. Try first; solutions are in `solutions/`, so avoid opening that folder.

## Starting over

The answers live in the exercise files, so `git checkout exercises/` resets them all.

## Adding your own

1. Create `NN-topic/NN-name.sql` with the same header format: `-- Database:`, `-- Order matters:`, then the question.
2. Put the reference query at the same path under `solutions/`.
