defmodule Macs.Repo.Migrations.AddPostFields do
  use Ecto.Migration

  def change do
    alter table("posts") do
      add :parent_post_id, :id, null: true, default: nil

      add :post_number, :integer
      add :depth, :integer

      add :deleted, :boolean, default: false

      add :edits_count, :integer
      add :last_edited_at, :naive_datetime, null: true, default: nil
    end

    create unique_index(:posts, [:topic_id, :parent_post_id, :depth, :post_number])
    create unique_index(:posts, [:parent_post_id, :post_number])
    create index(:posts, [:topic_id, :id], where: "not deleted") # for fetching latest post from topic
  end
end
