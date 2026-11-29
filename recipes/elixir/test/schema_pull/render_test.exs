defmodule SchemaPull.RenderTest do
  use ExUnit.Case, async: true

  test "maps the shared fixture to ecto schemas" do
    customers = %{
      name: "customers",
      columns: [
        column("id", :integer, nullable: false, has_default: true, generated: true, primary_key: true),
        column("name", :string, nullable: false),
        column("email", :string, nullable: true),
        column("active", :boolean, nullable: false, has_default: true),
        column("created_at", :utc_datetime, nullable: false, has_default: true)
      ],
      foreign_keys: [],
      unique_columns: ["email"]
    }

    orders = %{
      name: "orders",
      columns: [
        column("id", :integer, nullable: false, has_default: true, generated: true, primary_key: true),
        column("customer_id", :integer, nullable: false),
        column("total", :decimal, nullable: false),
        column("note", :string, nullable: true),
        column("created_at", :naive_datetime, nullable: false, has_default: true)
      ],
      foreign_keys: [
        %{column: "customer_id", referenced_table: "customers", referenced_column: "id"}
      ],
      unique_columns: []
    }

    files = SchemaPull.Render.render([customers, orders], "SchemaPull")
    customer = files["customer.ex"]
    order = files["order.ex"]

    assert customer =~ "defmodule SchemaPull.Customer do"
    assert customer =~ "schema \"customers\" do"
    assert customer =~ "field :name, :string"
    assert customer =~ "field :active, :boolean"
    assert customer =~ "field :created_at, :utc_datetime"
    refute customer =~ "field :id"
    assert customer =~ "has_many :orders, SchemaPull.Order, foreign_key: :customer_id"
    assert customer =~ "validate_required([:name])"
    assert customer =~ "unique_constraint(:email)"

    assert order =~ "schema \"orders\" do"
    assert order =~ "belongs_to :customer, SchemaPull.Customer, foreign_key: :customer_id"
    refute order =~ "field :customer_id"
    assert order =~ "field :total, :decimal"
    assert order =~ "validate_required([:customer_id, :total])"
  end

  test "maps mysql tinyint(1) to boolean and postgres timestamptz to utc_datetime" do
    assert SchemaPull.Types.ecto(:mysql, "tinyint", "tinyint(1)") == :boolean
    assert SchemaPull.Types.ecto(:mysql, "bigint", "bigint") == :integer
    assert SchemaPull.Types.ecto(:postgres, "timestamp with time zone", "timestamptz") == :utc_datetime
    assert SchemaPull.Types.ecto(:sqlite, "BOOLEAN", "") == :boolean
    assert SchemaPull.Types.ecto(:sqlite, "NUMERIC(12, 2)", "") == :decimal
  end

  defp column(name, type, opts) do
    %{
      name: name,
      ecto_type: type,
      nullable: Keyword.get(opts, :nullable, true),
      has_default: Keyword.get(opts, :has_default, false),
      generated: Keyword.get(opts, :generated, false),
      primary_key: Keyword.get(opts, :primary_key, false)
    }
  end
end
