# schema-pull

Importa o schema que já está no banco. O agente roda um comando e só mexe no gerador quando o mapeamento sai errado.

Cobre Postgres, MySQL, MariaDB e SQLite, numa versão atual e numa versão antiga de cada servidor. SQLite é o cliente do sistema, com SQL que evita recursos novos (`STRICT`, colunas geradas).

## O que dizer para o agente

O texto em [`prompts/usar-a-ferramenta.md`](prompts/usar-a-ferramenta.md) é o pedido. A regra curta está em [`AGENTS.md`](AGENTS.md).

## Qual comando usar

| Stack | Bancos | Comando |
| --- | --- | --- |
| TypeScript, Drizzle | Postgres, MySQL, MariaDB, SQLite | `npx drizzle-kit pull` |
| TypeScript, Kysely | Postgres, MySQL, MariaDB, SQLite | `npx kysely-codegen` |
| Laravel | Postgres, MySQL, MariaDB | `php artisan code:models` |
| Rust, SeaORM | Postgres, MySQL, MariaDB, SQLite | `sea-orm-cli generate entity` |
| Rust, Diesel | Postgres, MySQL, MariaDB, SQLite | `diesel print-schema` |
| Go, Jet | Postgres, MySQL, MariaDB, SQLite | `jet` |
| Elixir, Ecto | Postgres, MySQL, MariaDB, SQLite | `mix schema_pull` |

MariaDB entra pelo dialeto MySQL no Drizzle, no Kysely, no SeaORM e no Diesel. O Jet tem `-source=mariadb`. O Laravel 11+ tem conexão `mariadb`. O `mix schema_pull` aceita URL `mysql://` e `mariadb://`.

`introspex` 0.3.0 (`mix ecto.gen.schema`) gera Ecto a partir de Postgres, inclusive views e enums. Não cobre MySQL, MariaDB nem SQLite. Para esses três o gerador deste repositório é o `mix schema_pull`. Ele também lê Postgres, com um mapeamento menor que o do Introspex.

Prisma ORM 8 ainda está em release candidate e separou MySQL e SQLite em pacotes de preview. Este repositório não usa Prisma. O comando TypeScript verificado aqui é o Drizzle. `drizzle-kit pull` nesta versão não tem a flag `--init`.

sqlc lê arquivos SQL, não o banco ao vivo. Para gerar `models.go` com sqlc, despeje o schema (`pg_dump --schema-only`, `mysqldump --no-data` ou `sqlite3 .schema`) e rode `sqlc generate`. O Jet lê o banco direto e é o comando Go deste repositório.

## Subir os bancos de exemplo

As credenciais são `schema` / `schema`. Elas só existem nesses containers, publicados em `127.0.0.1`. Não as reuse.

```bash
./scripts/install-tools.sh
./scripts/load.sh
./scripts/pull-all.sh
```

`install-tools.sh` instala `sea-orm-cli` e `diesel_cli` com Cargo, e `jet` com `go install`.

| Serviço | Imagem | Porta em 127.0.0.1 |
| --- | --- | --- |
| `pg-new` | `postgres:19` | 55419 |
| `pg-old` | `postgres:15` | 55415 |
| `mysql-new` | `mysql:9.5` | 53395 |
| `mysql-old` | `mysql:5.7` | 53357 |
| `maria-new` | `mariadb:13.1` | 53331 |
| `maria-old` | `mariadb:10.11` | 53311 |
| `sqlite` | cliente do sistema | arquivo `engines/sqlite/app.db` |

O fixture é o mesmo em todos: `customers` e `orders`, com chave estrangeira, unique, booleano, decimal, texto nulo e timestamp. O SQL de cada dialeto está em `engines/sql/`.

## Vários bancos no mesmo projeto

Um arquivo de config por banco, como no Drizzle:

```bash
npx drizzle-kit pull --config drizzle.config.postgres.ts
npx drizzle-kit pull --config drizzle.config.mysql.ts
```

O exemplo executável usa uma config só e escolhe o dialeto por `SCHEMA_PULL_DIALECT`, porque o script roda os sete alvos em sequência. No aplicativo, deixe o dialeto escrito no arquivo.

Laravel, um artisan por conexão, depois de `php artisan vendor:publish --tag=reliese-models`:

```bash
php artisan code:models --connection=mysql
php artisan code:models --connection=pgsql
php artisan code:models --table=customers --connection=mysql
```

O pacote é `reliese/laravel` 1.4.0. Ele não carrega a config sozinho: sem `config/models.php` o caminho de saída fica vazio e o artisan falha com `mkdir(): Invalid path`. O script publica essa config. A imagem `composer:2` só tem `pdo_sqlite`. `recipes/laravel/Dockerfile` acrescenta `pdo_pgsql` e `pdo_mysql`. Os containers de exemplo escutam em `127.0.0.1`, então o PHP entra na rede do Compose (`pg-new`, `mysql-new`, `maria-new`) em vez de usar a porta publicada no host.

Reliese 1.4.0 no Laravel 13 chama `SQLiteConnection::getDoctrineConnection`, método que o framework removeu. SQLite não gera modelo aqui. Para não perder edição manual na próxima geração, `base_files` em `config/models.php`.

## O que conferir no diff

- nulidade e default (o default fica no banco; o changeset do `mix schema_pull` não exige a coluna de novo)
- `tinyint(1)`: Reliese, Diesel e `mix schema_pull` emitem booleano. Drizzle emite `tinyint()` e o script acrescenta o import que o kit esquece (`tinyint` e, na MariaDB, `bigint`). SeaORM emite `i8`. Kysely emite `number`
- na MariaDB, o Drizzle grava `.default('NULL')` em coluna anulável sem default. O script remove isso
- `timestamptz` vira `utc_datetime` no Postgres gerado pelo `mix schema_pull` e pelo Introspex
- chave estrangeira vira associação no Ecto, no Introspex e no Reliese
- nome no plural (`customers` → `Customer`). Plural irregular é lugar de ajustar o gerador

O gerador Elixir é de propósito pequeno. Não emite enum, array, view, índice parcial nem unique composto. Quando o banco tiver isso, altere `recipes/elixir` e rode `mix schema_pull` de novo. Esse é o ajuste que vale token: o gerador, não cada tabela.

`drizzle-kit` 0.31.11 consulta `information_schema.check_constraints`. MySQL 5.7 não tem essa tabela, então o pull desse servidor para. MySQL 9.5 e MariaDB 10.11 têm.

O Kysely recebe o caminho do arquivo SQLite. Um URL `file:` faz o `better-sqlite3` recusar abrir o banco.

## Evidência

A matriz do que este checkout executou está em [`EVIDENCE.md`](EVIDENCE.md). Os arquivos em `samples/` são a saída dessa execução, para ver o formato. Não os copie para outro banco. Rode o comando de novo.
