defmodule Macs.Repo.Migrations.CreatePosts do
  use Ecto.Migration

  def change do
    create table(:posts) do
      add :text, :string # now text since 20221224203412_post_text_size_larger.exs
      add :user_id, references(:users, on_delete: :nothing)
      add :topic_id, references(:topics, on_delete: :nothing)

      # add :edit_count, :integer, default: 0, null: false # 20221214165410_add_post_fields.exs
      # add :deleted_at, :naive_datetime
      
      # see also 20221214165410_add_post_fields.exs

      timestamps()
    end

    create index(:posts, [:user_id])
    create index(:posts, [:topic_id])
  end
end
