defmodule Macs.Repo.Migrations.CreateTopics do
  use Ecto.Migration

  def change do
    create table(:topics) do
      add :title, :string
      add :slug, :string
      add :description, :string
      add :locked, :boolean, default: false, null: false
      add :sticky, :boolean, default: false, null: false
      # add :hidden, :boolean, default: false, null: false # since 20230102135646_topic_add_hidden.exs
      add :view_count, :integer, default: 0, null: false
      add :post_count, :integer, default: 0, null: false
      add :root_post_count, :integer, default: 0, null: false
      # is now :topic_category_id after 20221207160529_fix_topics_last_post_column_name
      add :topic_category, :integer #references(:topic_category, on_delete: :nothing)
      add :created_by_user_id, references(:users, on_delete: :nothing)
      add :last_post, :integer #references(:post, on_delete: :nothing) # column name fixed from last_post to last_post_id in 20221207160529_fix_topics_last_post_column_name

      timestamps()
    end

    create unique_index(:topics, [:slug])
    create index(:topics, [:topic_category])
    create index(:topics, [:created_by_user_id])
    create index(:topics, [:last_post])
  end
end
