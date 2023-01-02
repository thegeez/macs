defmodule Macs.Repo.Migrations.PostsAddDeletedAt do
  use Ecto.Migration

  def change do
    alter table(:posts) do
      add :deleted_at, :naive_datetime
      remove :deleted
    end
    
  end
end
