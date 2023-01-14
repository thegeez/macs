defmodule Macs.Repo.Migrations.CalendarEventUniquePerType do
  use Ecto.Migration

  def change do
    drop_if_exists index(:calendars_events, [:column_names_ignore], name: :calendar_event_unique)

    create unique_index(:calendars_events, [:event_id, "coalesce(calendar_id,-1)", "coalesce(user_id, -1)", :ref_type], name: :calendar_event_unique)
  end
end
