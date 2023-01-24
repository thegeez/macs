defmodule Macs.Repo.Migrations.AddUserNotifications do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :notification_count, :integer, default: 0, null: false
    end

    create table(:notifications) do
      add :user_id, references(:users, on_delete: :nothing)

      # one of these should be non-null and at most single non-null
      add :post_id, references(:posts, on_delete: :nothing)
      add :topic_id, references(:topics, on_delete: :nothing)
      add :event_id, references(:events, on_delete: :nothing)
      # TODO add other ref types here (similar to reports)

      # POST_MENTION, POST_REPLY, TOPIC_REPLY etc
      add :notification_type, :string, size: 20

      add :read_at, :naive_datetime

      timestamps()
    end
    
    create index(:notifications, [:user_id])

    # when adding a field :post_id/:topic_id drop and update this index with its inclusion
    #create unique_index(:notifications, [:user_id, :post_id, :topic_id, :notification_type])
    create unique_index(:notifications, [:user_id, "coalesce(post_id, -1)", "coalesce(topic_id, -1)", "coalesce(event_id, -1)", :notification_type], name: :notification_unique)

        create constraint(:notifications, :notification_single_type, check: "
    (
    ( CASE WHEN topic_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN event_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN post_id IS NULL THEN 0 ELSE 1 END
    ) = 1
    )")

  end
end
