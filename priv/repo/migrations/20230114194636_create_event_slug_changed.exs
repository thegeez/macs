defmodule Macs.Repo.Migrations.CreateEventSlugChanged do
  use Ecto.Migration

  def change do
    create table(:event_slug_changed) do

      add :slug_before, :string, size: 160, null: false
      add :slug_after, :string, size: 160, null: false

      timestamps()
    end

    create unique_index(:event_slug_changed, [:slug_before, :slug_after])
  end
end
