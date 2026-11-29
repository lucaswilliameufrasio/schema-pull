defmodule Mix.Tasks.SchemaPull do
  use Mix.Task

  @shortdoc "Generate Ecto schemas from Postgres, MySQL, MariaDB, or SQLite"

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    {opts, _rest, _invalid} =
      OptionParser.parse(args, strict: [url: :string, out: :string, prefix: :string])

    url = opts[:url] || System.get_env("DATABASE_URL")

    if is_nil(url) or url == "" do
      Mix.raise("pass --url or set DATABASE_URL")
    end

    out = opts[:out] || "tmp/schema_pull"
    prefix = opts[:prefix] || "SchemaPull"
    count = SchemaPull.Generate.write(url, out, prefix)
    Mix.shell().info("schema_pull wrote #{count} schema(s) to #{out}")
  end
end
