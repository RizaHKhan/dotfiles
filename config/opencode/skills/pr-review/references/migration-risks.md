# Migration risk checklist

Use this for every migration, seeder, backfill, or schema-affecting model change
in the PR. Assume a rolling deploy: the **old code runs against the new schema**
for some period of time, and a rollback runs the **new schema against the old code**.

## Blockers

- `DROP TABLE` / `DROP COLUMN` / `TRUNCATE` on anything that holds data, unless
  a previous release already stopped reading and writing it (ask, or look for
  evidence in the git history).
- Renaming a table or column in one step. It should be add new → dual-write →
  backfill → switch reads → drop old, spread over several deploys.
- Changing a column type in a way that loses data (shrinking a varchar,
  float→int, dropping a timezone).
- `UPDATE` / `DELETE` with no `WHERE`, or with a `WHERE` that could match far
  more rows than intended.
- Adding `NOT NULL` to an existing column without first backfilling it and
  making sure all writers set it.
- A `down()` that is missing, throws, or doesn't actually reverse `up()`, when
  the repo's other migrations have working rollbacks.
- Changing or deleting a migration that has already been merged or run
  (edits to existing migration files instead of adding new ones).

## Major

- Adding an index on a large table without the online option
  (Postgres `CREATE INDEX CONCURRENTLY`, MySQL `ALGORITHM=INPLACE, LOCK=NONE`).
  Note: `CONCURRENTLY` can't run inside a transaction.
- Adding a column with a volatile default, or a non-null column with no default,
  on engines/versions where that rewrites the table.
- Adding a foreign key without `NOT VALID` + a separate `VALIDATE` on large tables (Postgres).
- Data backfills inside the schema migration, or with no batching.
- Migration timestamp/sequence older than the latest migration on the base
  branch (it may never run, or run out of order).
- Seeders that will run in production and overwrite real data.
- ORM model changes with no matching migration, or migrations with no matching model change.

## Minor

- New foreign key columns with no index.
- Naming that doesn't match the existing conventions.
- No comment explaining a non-obvious data migration.

## Framework hints

- **Laravel:** `database/migrations/*.php`. Check `down()`, `->change()` (needs
  doctrine/dbal on older versions), `Schema::dropIfExists`, `->nullable()` on new columns.
- **Rails:** `db/migrate/*.rb`. Check `change` vs `up`/`down` reversibility,
  `disable_ddl_transaction!` with `algorithm: :concurrently`, `db/schema.rb` diff.
- **Django:** `*/migrations/*.py`. Check `RunPython` has a reverse function,
  `AlterField`, `RemoveField`, and that `makemigrations --check` would pass.
- **Prisma / Drizzle / Knex / TypeORM:** check the generated SQL, not just the schema file.
- **Raw SQL:** read the statements directly. Assume nothing is wrapped in a transaction.
