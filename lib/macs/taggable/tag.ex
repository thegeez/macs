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

  def update_event_tag_changeset(tag, attrs) do
    # only to be used when added taggings to events with nested tags!
    tag
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, min: 3, max: 20)
    |> Macs.Util.validate_slug(:name)
    |> unique_constraint(:name, name: :tags_name_index)
    # can't use on_conflict: :nothing, because we need an id returned
    |> Map.put(:repo_opts, [on_conflict: {:replace, [:name]}, conflict_target: [:name]])
  end

  def admin_rename_tag_changeset(tag, attrs) do
    # only to be used when added taggings to events with nested tags!
    tag
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, min: 3, max: 20)
    |> Macs.Util.validate_slug(:name)
    |> unique_constraint(:name, name: :tags_name_index)
  end
end
