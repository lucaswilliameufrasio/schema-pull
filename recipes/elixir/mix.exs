defmodule SchemaPull.MixProject do
  use Mix.Project

  def project do
    [
      app: :schema_pull,
      version: "0.1.0",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      {:ecto, "~> 3.14"},
      {:ecto_sql, "~> 3.14"},
      {:postgrex, "~> 0.23"},
      {:myxql, "~> 0.9"},
      {:ecto_sqlite3, "~> 0.26"},
      {:introspex, "~> 0.3", only: :dev, runtime: false}
    ]
  end
end
