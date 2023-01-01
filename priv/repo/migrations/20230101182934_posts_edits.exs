defmodule Macs.Repo.Migrations.PostsEdits do
  use Ecto.Migration

  def change do
    create table(:post_edits) do
      add :user_id, references(:users, on_delete: :nothing)
      add :post_id, references(:posts, on_delete: :nothing)

      add :text_before, :string

      timestamps()
    end

    create unique_index(:post_edits, [:post_id, :id])
  end
end
