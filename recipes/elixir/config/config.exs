import Config

config :logger, level: :warning

config :schema_pull, SchemaPull.Repo,
  url: System.get_env("DATABASE_URL") || "postgres://schema:schema@127.0.0.1:55419/schema",
  pool_size: 1
