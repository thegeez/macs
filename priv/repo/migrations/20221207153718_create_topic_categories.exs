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
      add :last_topic_id, references(:topics, on_delete: :nothing)

      timestamps()
    end

    alter table(:topics) do
      modify :topic_category_id, references(:topic_categories, on_delete: :nothing)
    end
    create index(:topics, [:topic_category_id])

    create unique_index(:topic_categories, [:slug])
    create index(:topic_categories, [:created_by_user_id])
    create index(:topic_categories, [:last_topic_id])
  end
end
