defmodule Macs.Repo.Migrations.CreateTopicCategories do
  use Ecto.Migration

  def change do
    create table(:topic_categories) do
      add :title, :string
      add :slug, :string
      add :description, :string
      add :view_count, :integer
      add :topic_count, :integer
      add :position, :integer
      add :created_by_user_id, references(:users, on_delete: :nothing)
      # now last_topic_id after 20221207160529_fix_topics_last_post_column_name
      add :last_topic, references(:topics, on_delete: :nothing)

      timestamps()
    end

    create unique_index(:topic_categories, [:slug])
    create index(:topic_categories, [:created_by_user_id])
    create index(:topic_categories, [:last_topic])
  end
end
