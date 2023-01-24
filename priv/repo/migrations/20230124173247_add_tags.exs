defmodule Macs.Repo.Migrations.AddTags do
  use Ecto.Migration

  def change do
    create table(:tags) do
      add :name, :string, size: 20, null: false

      timestamps()
    end

    create unique_index(:tags, [:name])

    create table(:taggings) do
      add :tag_id, references(:tags, on_delete: :nothing)
      add :event_id, references(:events, on_delete: :nothing)

      timestamps()
    end

    create index(:taggings, [:tag_id])
    create index(:taggings, [:event_id])
    create unique_index(:taggings, [:tag_id, :event_id], name: :taggings_unique)
  end
end
