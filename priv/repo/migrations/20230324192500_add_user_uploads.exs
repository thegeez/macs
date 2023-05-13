defmodule Macs.Repo.Migrations.AddUserUploads do
  use Ecto.Migration

  def change do
    create table(:uploads) do
      add :user_id, references(:users, on_delete: :nothing)
      add :url, :string

      timestamps()
    end

    create index(:uploads, [:user_id])
  end
end
