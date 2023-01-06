defmodule Macs.Repo.Migrations.CreateReports do
  use Ecto.Migration

  def change do
    create table(:reports) do
      add :reporting_user_id, references(:users, on_delete: :nothing)

      # one of these should be non-null and at most single non-null
      add :post_id, references(:posts, on_delete: :nothing)
      add :topic_id, references(:topics, on_delete: :nothing)
      # add :user_id, references(:users, on_delete: :nothing) # added with 20230104220807_report_add_user_reports.exs

      add :handled_user_id, references(:users, on_delete: :nothing)

      timestamps()
    end

    # when adding report target type, drop this index and create one with the new type added
    #create index(:reports, [:reporting_user_id, :post_id, :topic_id])
    # need coalesce as NULL fields don't equals!
    create index(:reports, [:reporting_user_id, "coalesce(post_id, -1)", "coalesce(topic_id, -1)"], name: :reports_unique)

  end
end
