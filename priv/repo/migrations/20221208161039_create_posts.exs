defmodule Macs.Repo.Migrations.CreatePosts do
  use Ecto.Migration

  def change do
    create table(:posts) do
      add :text, :string # now text since 20221224203412_post_text_size_larger.exs
      add :user_id, references(:users, on_delete: :nothing)
      add :post_tree_id, references(:post_trees, on_delete: :nothing)

      add :parent_post_id, :id, null: true, default: nil

      add :edits_count, :integer, default: 0, null: false
      add :last_edited_at, :naive_datetime, null: true, default: nil

      add :deleted_at, :naive_datetime, default: nil

      timestamps()
    end

    alter table(:topics) do
      modify :last_post_id, references(:posts, on_delete: :nothing)
    end
    
    create index(:posts, [:user_id])
    create index(:posts, [:post_tree_id])

    create index(:posts, [:post_tree_id, :id], where: "deleted_at IS NULL") # for fetching latest post from topic

  end
end
