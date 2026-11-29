defmodule SchemaPull.Generate do
  @moduledoc false

  def write(url, out, prefix) do
    out = Path.expand(out)
    repo_root = find_repo(File.cwd!())

    cond do
      out == repo_root ->
        raise "schema_pull refuses to replace the repository root"

      not String.starts_with?(out, repo_root <> "/") ->
        raise "schema_pull refuses to write outside the repository: #{out}"

      true ->
        :ok
    end

    {kind, repo, stop} = connect(url)

    try do
      tables = SchemaPull.Catalog.load(kind, repo)

      if tables == [] do
        raise "schema_pull found no tables"
      end

      files = SchemaPull.Render.render(tables, prefix)
      File.rm_rf!(out)
      File.mkdir_p!(out)

      Enum.each(files, fn {name, body} ->
        File.write!(Path.join(out, name), body)
      end)

      map_size(files)
    after
      stop.()
    end
  end

  defp connect(url) do
    cond do
      String.starts_with?(url, "postgres://") or String.starts_with?(url, "postgresql://") ->
        start_url(:postgres, SchemaPull.Repo, url)

      String.starts_with?(url, "mysql://") or String.starts_with?(url, "mariadb://") ->
        start_url(:mysql, SchemaPull.MysqlRepo, normalize_mysql(url))

      String.starts_with?(url, "sqlite:") ->
        path = sqlite_path(url)
        start_sqlite(path)

      true ->
        raise "schema_pull expected postgres, mysql, mariadb, or sqlite URL, got #{redact(url)}"
    end
  end

  defp start_url(kind, repo, url) do
    case repo.start_link(url: url, pool_size: 1) do
      {:ok, pid} ->
        {kind, repo, fn -> GenServer.stop(pid) end}

      {:error, reason} ->
        raise "schema_pull could not connect to #{redact(url)}: #{inspect(reason)}"
    end
  end

  defp start_sqlite(path) do
    case SchemaPull.SqliteRepo.start_link(database: path, pool_size: 1) do
      {:ok, pid} ->
        {:sqlite, SchemaPull.SqliteRepo, fn -> GenServer.stop(pid) end}

      {:error, reason} ->
        raise "schema_pull could not open #{path}: #{inspect(reason)}"
    end
  end

  defp normalize_mysql(url) do
    String.replace_prefix(url, "mariadb://", "mysql://")
  end

  defp sqlite_path("sqlite:" <> rest) do
    cond do
      String.starts_with?(rest, "///") ->
        String.replace_prefix(rest, "//", "")

      String.starts_with?(rest, "//") ->
        String.replace_prefix(rest, "//", "")

      true ->
        rest
    end
  end

  defp redact(url) do
    Regex.replace(~r{//[^/@]*@}, url, "//***@")
  end

  defp find_repo(dir) do
    cond do
      File.dir?(Path.join(dir, ".git")) ->
        dir

      dir == "/" ->
        raise "schema_pull could not find the git root"

      true ->
        find_repo(Path.dirname(dir))
    end
  end
end
