defmodule Macs.Calendar.CalendarEvent do
  use Ecto.Schema
  import Ecto.Changeset
  
  alias Macs.Calendar.{Calendar, Event}

  @ref_types ["ROOT"] # maybe later "EMBED | SHARE etc"
  
  @primary_key false
  schema "calendars_events" do
    belongs_to :calendar, Calendar
    belongs_to :event, Event

    field :ref_type, :string

    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    params = Map.put(params, if params[:event_id] do :ref_type else "ref_type" end, "ROOT")
    struct
    |> cast(params, [:calendar_id, :event_id, :ref_type])
    |> validate_inclusion(:ref_type, @ref_types)
    |> validate_required([:calendar_id, :event_id, :ref_type])
  end

end
