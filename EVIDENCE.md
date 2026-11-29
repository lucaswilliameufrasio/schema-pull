# Evidência

Execução em 2026-11-28. `./scripts/pull-all.sh` terminou com código 0. Os dois buracos conhecidos aparecem como `unsupported` e não derrubam o script.

Não rodei um binário antigo de SQLite. O cliente usado é `/usr/bin/sqlite3` 3.54.1. O SQL evita `STRICT` e coluna gerada.

As credenciais dos containers são só deste exemplo, em `127.0.0.1`. Elas não aparecem em `samples/`.

## Versões

| Peça | Versão |
| --- | --- |
| drizzle-kit | 0.31.11 |
| drizzle-orm | 0.45.4 (`compatibilityVersion` 10) |
| kysely | 0.29.9 |
| kysely-codegen | 0.20.0 |
| typescript | 5.9.3 (a 7.0.2 existe; o peer do kysely-codegen pede `^5.9.3`) |
| pg | 8.23.1 |
| mysql2 | 3.24.6 |
| better-sqlite3 | 12.11.1 |
| sea-orm-cli | 2.0.4 |
| diesel | 2.4.0, com `postgres`, `mysql`, `sqlite` e `mariadb` |
| go-jet | módulo v2.16.1 (`jet --version` imprime v2.16.0) |
| introspex | 0.3.0, task `mix ecto.gen.schema` |
| Elixir / OTP | 1.19.5 / 28 |
| reliese/laravel | 1.4.0 |
| doctrine/dbal | 4.6.0 |
| laravel/framework | 13.44.1 |
| PHP da imagem | 8.5.13, com `pdo_pgsql`, `pdo_mysql` e `pdo_sqlite` |
| Postgres | 19 e 15 |
| MySQL | 9.5 e 5.7 |
| MariaDB | 13.1 e 10.11 |

`mix test` em `recipes/elixir`: 2 testes, 0 falhas. Não há workflow de CI.

## Matriz

`ok` quer dizer que o comando saiu 0 e a saída contém `customers`. `unsupported` é um limite confirmado do gerador, descrito abaixo.

| Comando | Postgres 19 | Postgres 15 | MySQL 9.5 | MySQL 5.7 | MariaDB 13.1 | MariaDB 10.11 | SQLite 3.54.1 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `drizzle-kit pull` | ok | ok | ok | unsupported | ok | ok | ok |
| `kysely-codegen` | ok | ok | ok | ok | ok | ok | ok |
| `sea-orm-cli generate entity` | ok | ok | ok | ok | ok | ok | ok |
| `diesel print-schema` | ok | ok | ok | ok | ok | ok | ok |
| `jet` | ok | ok | ok | ok | ok | ok | ok |
| `mix schema_pull` | ok | ok | ok | ok | ok | ok | ok |
| `mix ecto.gen.schema` (introspex) | ok | ok | não cobre | não cobre | não cobre | não cobre | não cobre |
| `php artisan code:models` | ok | ok | ok | ok | ok | ok | unsupported |

`pull-all.sh` roda o Laravel nos quatro alvos atuais (`pg-new`, `mysql-new`, `maria-new`, `sqlite`). Postgres 15, MySQL 5.7 e MariaDB 10.11 foram gerados no mesmo dia com `scripts/pull-laravel.sh` e também saíram 0.

## Limites que a saída mostrou

- Drizzle no MySQL 5.7 consulta `information_schema.check_constraints`. Essa tabela não existe no 5.7 (erro 1109). MySQL 9.5 e MariaDB 10.11 têm a tabela.
- Drizzle emite `tinyint()` para `TINYINT(1)` e, na MariaDB, esquece `bigint` no import. O script completa o import. Na MariaDB o kit também grava `.default('NULL')` em coluna anulável sem default. O script remove isso.
- Kysely e SeaORM no MySQL/MariaDB deixam `TINYINT(1)` como número (`number` e `i8`). Diesel, Reliese e `mix schema_pull` emitem booleano.
- SeaORM no SQLite mapeia `DATETIME` e `NUMERIC` para `String`. Diesel mapeia para `Timestamp` e `Double`. Drizzle no SQLite usa `numeric()` para o booleano, o timestamp e o decimal.
- `mix schema_pull` não emite enum, array, view, índice parcial nem unique composto. Plural irregular continua sendo ajuste do gerador.
- Reliese 1.4.0 no Laravel 13 chama `SQLiteConnection::getDoctrineConnection`, que o framework removeu. Postgres, MySQL e MariaDB geram. A imagem `composer:2` pura não tem `pdo_pgsql` nem `pdo_mysql`.
- `drizzle-kit pull` 0.31.11 não tem `--init`.
