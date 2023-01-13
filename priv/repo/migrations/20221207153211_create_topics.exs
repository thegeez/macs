defmodule Macs.Repo.Migrations.CreateTopics do
  use Ecto.Migration

  def change do
    create table(:topics) do
      add :title, :string
      add :slug, :string
      add :description, :string
      add :locked, :boolean, default: false, null: false
      add :sticky, :boolean, default: false, null: false
      add :hidden, :boolean, default: false, null: false
      add :view_count, :integer, default: 0, null: false
      add :post_count, :integer, default: 0, null: false

      add :topic_category_id, :integer  #references(:topic_category, on_delete: :nothing) # modified in create_topic_categories
      add :created_by_user_id, references(:users, on_delete: :nothing)
      add :last_post_id, :integer # references(:posts, on_delete: :nothing) # modified in create_posts

      timestamps()
    end

    create unique_index(:topics, [:slug])
    # create index(:topics, [:topic_category]) # added in create_topic_categories
    create index(:topics, [:created_by_user_id])
    create index(:topics, [:last_post_id])

    create table(:post_trees) do
      add :root_post_count, :integer, default: 0, null: false

      add :topic_id, references(:topics, on_delete: :nothing)
      add :event_id, :integer # references(:events, on_delete: :nothing) # modified in create_events
      add :calendar_event_id, :integer # references(:calendars_events, on_delete: :nothing) # modified in create_events
      add :calendar_id, :integer # references(:calendars, on_delete: :nothing) # modified in create_events

      timestamps()
    end

    create index(:post_trees, ["coalesce(topic_id, -1)", "coalesce(event_id, -1)", "coalesce(calendar_event_id, -1)"], name: :post_tree_unique)
    create constraint(:post_trees, :post_tree_single_parent, check: "
    (
    ( CASE WHEN topic_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN event_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN calendar_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN calendar_event_id IS NULL THEN 0 ELSE 1 END
    ) = 1
    )")
  end
end
