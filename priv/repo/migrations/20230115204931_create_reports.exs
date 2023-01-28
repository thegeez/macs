defmodule Macs.Repo.Migrations.CreateReports do
  use Ecto.Migration

  def change do
    create table(:reports) do
      add :reporting_user_id, references(:users, on_delete: :nothing)

      # one of these should be non-null and at most single non-null
      add :post_id, references(:posts, on_delete: :nothing)
      add :topic_id, references(:topics, on_delete: :nothing)
      add :user_id, references(:users, on_delete: :nothing)
      add :event_id, references(:events, on_delete: :nothing)
      
      add :handled_user_id, references(:users, on_delete: :nothing)

      timestamps()
    end

    # when adding report target type, drop this index and create one with the new type added
    # need coalesce as NULL fields don't equals!
    create index(:reports, [:reporting_user_id, "coalesce(post_id, -1)", "coalesce(topic_id, -1)", "coalesce(user_id, -1)", "coalesce(event_id, -1)"], name: :reports_unique)


    create constraint(:reports, :report_single_type, check: "
    (
    ( CASE WHEN topic_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN event_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN post_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN user_id IS NULL THEN 0 ELSE 1 END
    ) = 1
    )")
  end
end
