defmodule Macs.Taggable.Tag do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Taggable.Tagging

  schema "tags" do
    field :name, :string

    has_many :taggings, Tagging
    has_many :events, through: [:taggings, :event]

    timestamps()
  end

  def changeset(tag, attrs) do
    tag
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, min: 3, max: 20)
    |> Macs.Util.validate_slug(:name)
    |> unique_constraint(:name, name: :tags_name_index)
  end
end
