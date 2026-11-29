defmodule SchemaPull.Orders do
  @moduledoc false
  use Ecto.Schema
  import Ecto.Changeset

  
  schema "orders" do
    field :total, :decimal
    field :note, :string
    field :created_at, :utc_datetime
    belongs_to :customers, SchemaPull.Customers, foreign_key: :customer_id
  end

  
  @doc false
  def changeset(schema, attrs) do
    schema
    |> cast(attrs, [:customer_id, :total, :note, :created_at])
    |> validate_required([:customer_id, :total])
    
    
    |> foreign_key_constraint(:customer_id)
  end

end
