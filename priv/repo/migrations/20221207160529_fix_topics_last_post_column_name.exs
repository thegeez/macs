defmodule Macs.Repo.Migrations.FixTopicsLastPostColumnName do
  use Ecto.Migration

  def change do
    rename table(:topics), :last_post, to: :last_post_id
    rename table(:topics), :topic_category, to: :topic_category_id

    rename table(:topic_categories), :last_topic, to: :last_topic_id
  end
end
