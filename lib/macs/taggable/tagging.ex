defmodule Macs.Taggable.Tagging do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Taggable.Tag
  alias Macs.Calendar.Event

  schema "taggings" do
    belongs_to :tag, Tag
    belongs_to :event, Event

    timestamps()
  end

  def changeset(tagging, attrs) do
    tagging
    |> cast(attrs, [:event_id, :tag_id])
    |> validate_required([:event_id, :tag_id])
    |> unique_constraint(:name, name: :taggings_unique)
  end

end
