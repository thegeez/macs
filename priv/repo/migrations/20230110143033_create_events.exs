defmodule Macs.Repo.Migrations.CreateEvents do
  use Ecto.Migration

  def change do
    create table(:calendars) do
      add :created_by_user_id, references(:users, on_delete: :nothing)

      timestamps()
    end

    create table(:events) do
      add :event_date, :naive_datetime, null: false
      add :start_time, :time, null: false

      add :title, :string, size: 160, null: false
      add :slug, :string, size: 160, null: false

      add :body, :string

      add :location, :string
      
      add :created_by_user_id, references(:users)

      add :hidden, :boolean, default: false

      add :deleted_at, :naive_datetime

      add :topic_id, references(:topics)

      timestamps()
    end

    create unique_index(:events, [:slug])

    create table(:calendars_events) do
      add :calendar_id, references(:calendars)
      add :user_id, references(:users)
      add :event_id, references(:events)

      add :ref_type, :string, size: 20 # "ORIG | EMBED | SHARE | ATTENDING etc"

      timestamps()
    end
    
    create unique_index(:calendars_events, ["coalesce(calendar_id,-1)", "coalesce(user_id, -1)", :event_id], name: :calendar_event_unique)
    
    create constraint(:calendars_events, :user_or_calendar, check: "
(
    ( CASE WHEN calendar_id IS NULL THEN 0 ELSE 1 END
    + CASE WHEN user_id IS NULL THEN 0 ELSE 1 END
    ) = 1
)")
    
    alter table(:topics) do
      add :event_id, references(:events)
    end

  end
end
