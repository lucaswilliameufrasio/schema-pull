defmodule SchemaPull.Types do
  @moduledoc false

  def ecto(:postgres, data_type, udt_name) do
    cond do
      data_type in ["integer", "bigint", "smallint"] ->
        :integer

      data_type == "boolean" ->
        :boolean

      data_type in ["text", "character varying", "character"] ->
        :string

      data_type in ["numeric", "decimal"] ->
        :decimal

      data_type in ["real", "double precision"] ->
        :float

      data_type == "date" ->
        :date

      data_type == "timestamp with time zone" ->
        :utc_datetime

      data_type == "timestamp without time zone" ->
        :naive_datetime

      data_type == "time without time zone" ->
        :time

      data_type in ["json", "jsonb"] ->
        :map

      data_type == "bytea" ->
        :binary

      data_type == "uuid" ->
        :binary_id

      data_type == "ARRAY" ->
        {:array, array_element(udt_name)}

      true ->
        :string
    end
  end

  def ecto(:mysql, data_type, column_type) do
    cond do
      data_type == "tinyint" and String.contains?(column_type, "(1)") ->
        :boolean

      data_type in ["tinyint", "smallint", "mediumint", "int", "integer", "bigint"] ->
        :integer

      data_type in ["varchar", "char", "text", "tinytext", "mediumtext", "longtext", "enum", "set"] ->
        :string

      data_type in ["decimal", "numeric"] ->
        :decimal

      data_type in ["float", "double"] ->
        :float

      data_type == "date" ->
        :date

      data_type in ["datetime", "timestamp"] ->
        :naive_datetime

      data_type == "time" ->
        :time

      data_type == "json" ->
        :map

      data_type in ["blob", "tinyblob", "mediumblob", "longblob", "binary", "varbinary"] ->
        :binary

      true ->
        :string
    end
  end

  def ecto(:sqlite, declared_type, _detail) do
    normalized = declared_type |> to_string() |> String.upcase()

    cond do
      String.contains?(normalized, "BOOL") ->
        :boolean

      String.contains?(normalized, "INT") ->
        :integer

      String.contains?(normalized, "CHAR") or String.contains?(normalized, "CLOB") or
          String.contains?(normalized, "TEXT") ->
        :string

      String.contains?(normalized, "REAL") or String.contains?(normalized, "FLOA") or
          String.contains?(normalized, "DOUB") ->
        :float

      String.contains?(normalized, "DEC") or String.contains?(normalized, "NUM") ->
        :decimal

      String.contains?(normalized, "DATE") or String.contains?(normalized, "TIME") ->
        :naive_datetime

      String.contains?(normalized, "BLOB") ->
        :binary

      true ->
        :string
    end
  end

  defp array_element("_int2"), do: :integer
  defp array_element("_int4"), do: :integer
  defp array_element("_int8"), do: :integer
  defp array_element("_varchar"), do: :string
  defp array_element("_text"), do: :string
  defp array_element("_bool"), do: :boolean
  defp array_element("_uuid"), do: :binary_id
  defp array_element("_jsonb"), do: :map
  defp array_element("_json"), do: :map
  defp array_element(_), do: :string
end
