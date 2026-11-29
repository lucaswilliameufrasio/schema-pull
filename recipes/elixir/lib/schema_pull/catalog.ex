defmodule SchemaPull.Catalog do
  @moduledoc false

  def load(:postgres, repo) do
    columns =
      query(
        repo,
        """
        SELECT c.table_name AS table_name,
               c.column_name AS column_name,
               c.data_type AS data_type,
               c.udt_name AS udt_name,
               c.is_nullable AS is_nullable,
               c.column_default AS column_default,
               c.is_identity AS is_identity,
               c.ordinal_position AS ordinal_position
        FROM information_schema.columns c
        JOIN information_schema.tables t
          ON t.table_schema = c.table_schema
         AND t.table_name = c.table_name
        WHERE c.table_schema = 'public'
          AND t.table_type = 'BASE TABLE'
        ORDER BY c.table_name, c.ordinal_position
        """
      )

    primary_keys =
      query(
        repo,
        """
        SELECT kcu.table_name AS table_name,
               kcu.column_name AS column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
         AND tc.table_schema = kcu.table_schema
        WHERE tc.constraint_type = 'PRIMARY KEY'
          AND tc.table_schema = 'public'
        """
      )

    foreign_keys =
      query(
        repo,
        """
        SELECT tc.table_name AS table_name,
               kcu.column_name AS column_name,
               ccu.table_name AS referenced_table,
               ccu.column_name AS referenced_column
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
         AND tc.table_schema = kcu.table_schema
        JOIN information_schema.constraint_column_usage ccu
          ON ccu.constraint_name = tc.constraint_name
         AND ccu.table_schema = tc.table_schema
        WHERE tc.constraint_type = 'FOREIGN KEY'
          AND tc.table_schema = 'public'
        """
      )

    uniques =
      query(
        repo,
        """
        SELECT tc.table_name AS table_name,
               tc.constraint_name AS constraint_name,
               kcu.column_name AS column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
          ON tc.constraint_name = kcu.constraint_name
         AND tc.table_schema = kcu.table_schema
        WHERE tc.constraint_type = 'UNIQUE'
          AND tc.table_schema = 'public'
        """
      )

    build(:postgres, columns, primary_keys, foreign_keys, uniques)
  end

  def load(:mysql, repo) do
    columns =
      query(
        repo,
        """
        SELECT c.table_name AS table_name,
               c.column_name AS column_name,
               c.data_type AS data_type,
               c.column_type AS column_type,
               c.is_nullable AS is_nullable,
               c.column_default AS column_default,
               c.column_key AS column_key,
               c.extra AS extra,
               c.ordinal_position AS ordinal_position
        FROM information_schema.columns c
        JOIN information_schema.tables t
          ON t.table_schema = c.table_schema
         AND t.table_name = c.table_name
        WHERE c.table_schema = DATABASE()
          AND t.table_type = 'BASE TABLE'
        ORDER BY c.table_name, c.ordinal_position
        """
      )

    foreign_keys =
      query(
        repo,
        """
        SELECT table_name AS table_name,
               column_name AS column_name,
               referenced_table_name AS referenced_table,
               referenced_column_name AS referenced_column,
               constraint_name AS constraint_name
        FROM information_schema.key_column_usage
        WHERE table_schema = DATABASE()
          AND referenced_table_name IS NOT NULL
        """
      )

    uniques =
      query(
        repo,
        """
        SELECT table_name AS table_name,
               index_name AS constraint_name,
               column_name AS column_name,
               seq_in_index AS seq_in_index
        FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND non_unique = 0
          AND index_name <> 'PRIMARY'
        """
      )

    primary_keys =
      Enum.filter(columns, fn row -> row["column_key"] == "PRI" end)

    build(:mysql, columns, primary_keys, foreign_keys, uniques)
  end

  def load(:sqlite, repo) do
    tables =
      query(
        repo,
        """
        SELECT name AS table_name
        FROM sqlite_master
        WHERE type = 'table'
          AND name NOT LIKE 'sqlite_%'
        ORDER BY name
        """
      )

    Enum.map(tables, fn %{"table_name" => table} ->
      assert_ident(table)
      columns = query(repo, "PRAGMA table_info(#{table})")
      foreign_keys = query(repo, "PRAGMA foreign_key_list(#{table})")
      indexes = query(repo, "PRAGMA index_list(#{table})")

      mapped_columns =
        Enum.map(columns, fn row ->
          name = row["name"]
          declared = row["type"] || ""
          pk = row["pk"]

          %{
            name: name,
            ecto_type: SchemaPull.Types.ecto(:sqlite, declared, ""),
            nullable: row["notnull"] == 0,
            has_default: not is_nil(row["dflt_value"]),
            generated: pk != 0,
            primary_key: pk != 0
          }
        end)

      mapped_fks =
        Enum.map(foreign_keys, fn row ->
          %{
            column: row["from"],
            referenced_table: row["table"],
            referenced_column: row["to"]
          }
        end)

      unique_columns =
        indexes
        |> Enum.filter(fn row -> row["unique"] == 1 and row["origin"] != "pk" and row["partial"] != 1 end)
        |> Enum.flat_map(fn row ->
          index_name = row["name"]
          assert_ident(index_name)
          info = query(repo, "PRAGMA index_info(#{index_name})")

          if length(info) == 1 do
            [hd(info)["name"]]
          else
            []
          end
        end)

      %{
        name: table,
        columns: mapped_columns,
        foreign_keys: mapped_fks,
        unique_columns: unique_columns
      }
    end)
    |> reject_internal()
  end

  defp build(kind, columns, primary_keys, foreign_keys, uniques) do
    pk_set =
      MapSet.new(primary_keys, fn row -> {row["table_name"], row["column_name"]} end)

    fk_by_column =
      Map.new(foreign_keys, fn row ->
        {{row["table_name"], row["column_name"]},
         %{
           column: row["column_name"],
           referenced_table: row["referenced_table"],
           referenced_column: row["referenced_column"]
         }}
      end)

    unique_columns = single_column_uniques(uniques)

    columns
    |> Enum.group_by(& &1["table_name"])
    |> Enum.map(fn {table, rows} ->
      ordered = Enum.sort_by(rows, & &1["ordinal_position"])

      mapped =
        Enum.map(ordered, fn row ->
          detail = row["udt_name"] || row["column_type"] || ""
          default = row["column_default"]
          extra = row["extra"] || ""
          identity = row["is_identity"] == "YES"
          serial = is_binary(default) and String.starts_with?(default, "nextval(")
          generated = identity or serial or String.contains?(extra, "auto_increment")

          %{
            name: row["column_name"],
            ecto_type: SchemaPull.Types.ecto(kind, row["data_type"], detail),
            nullable: row["is_nullable"] == "YES",
            has_default: generated or present_default?(default),
            generated: generated,
            primary_key: MapSet.member?(pk_set, {table, row["column_name"]})
          }
        end)

      fks =
        ordered
        |> Enum.map(fn row -> Map.get(fk_by_column, {table, row["column_name"]}) end)
        |> Enum.reject(&is_nil/1)

      %{
        name: table,
        columns: mapped,
        foreign_keys: fks,
        unique_columns: Map.get(unique_columns, table, [])
      }
    end)
    |> reject_internal()
    |> Enum.sort_by(& &1.name)
  end

  defp single_column_uniques(rows) do
    rows
    |> Enum.group_by(fn row -> {row["table_name"], row["constraint_name"]} end)
    |> Enum.flat_map(fn {{table, _constraint}, group} ->
      if length(group) == 1 do
        [{table, hd(group)["column_name"]}]
      else
        []
      end
    end)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
  end

  defp present_default?(nil), do: false
  defp present_default?("NULL"), do: false
  defp present_default?(_), do: true

  defp reject_internal(tables) do
    Enum.reject(tables, fn table ->
      table.name in ["schema_migrations", "seaql_migrations"] or
        String.starts_with?(table.name, "_")
    end)
  end

  defp query(repo, sql) do
    result = Ecto.Adapters.SQL.query!(repo, sql, [])
    row_maps(result)
  end

  defp row_maps(result) do
    keys = Enum.map(result.columns, fn column -> column |> to_string() |> String.downcase() end)

    Enum.map(result.rows, fn row ->
      keys |> Enum.zip(row) |> Map.new()
    end)
  end

  defp assert_ident(name) do
    if name =~ ~r/^[A-Za-z_][A-Za-z0-9_]*$/ do
      name
    else
      raise "schema_pull refuses to interpolate identifier #{inspect(name)}"
    end
  end
end
