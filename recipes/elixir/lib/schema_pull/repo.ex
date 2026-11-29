defmodule SchemaPull.Repo do
  use Ecto.Repo,
    otp_app: :schema_pull,
    adapter: Ecto.Adapters.Postgres
end

defmodule SchemaPull.MysqlRepo do
  use Ecto.Repo,
    otp_app: :schema_pull,
    adapter: Ecto.Adapters.MyXQL
end

defmodule SchemaPull.SqliteRepo do
  use Ecto.Repo,
    otp_app: :schema_pull,
    adapter: Ecto.Adapters.SQLite3
end
