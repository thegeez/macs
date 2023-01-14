defmodule Macs.Calendar.EventSlugChanged do
  use Ecto.Schema

  schema "event_slug_changed" do

    field :slug_before, :string
    field :slug_after, :string

    timestamps()
  end
end
