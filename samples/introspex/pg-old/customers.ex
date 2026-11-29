defmodule SchemaPull.Customers do
  @moduledoc false
  use Ecto.Schema
  import Ecto.Changeset

  
  schema "customers" do
    field :name, :string
    field :email, :string
    field :active, :boolean
    field :created_at, :utc_datetime
    has_many :orders, SchemaPull.Orders, foreign_key: :customer_id
  end

  
  @doc false
  def changeset(schema, attrs) do
    schema
    |> cast(attrs, [:name, :email, :active, :created_at])
    |> validate_required([:name])
    
    |> unique_constraint(:email)
    
  end

end
