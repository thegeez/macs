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

  def update_event_tagging_changeset(tagging, attrs) do
    # assumes nested tags in attrs
    tagging
    |> cast(attrs, [:event_id])
    |> validate_required([:event_id])
    |> cast_assoc(:tag, with: &Tag.update_event_tag_changeset/2)
    |> unique_constraint(:name, name: :taggings_unique)
    |> Map.put(:repo_opts, [on_conflict: :nothing])
  end

end
