# schema-pull

The database already has the schema. Do not hand-write table mappings.

1. Pick the recipe for the language in `README.md`.
2. Run that recipe's script against the database URL.
3. Read the diff. Check names, nullability, foreign keys, and types.
4. When the output is wrong, change the generator or its config and run it again.
5. Do not copy a schema from another project.

`recipes/elixir` is the generator for MySQL, MariaDB, and SQLite, and a simpler Postgres path. `introspex` is the Postgres-only Hex package when the schema uses enums, arrays, or views.
