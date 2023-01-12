defmodule Macs.Calendar.CalendarEvent do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Accounts.User
  alias Macs.Calendar.{Calendar, Event}

  @ref_types ["ROOT"] # maybe later "EMBED | SHARE etc"
  
  @primary_key false
  schema "calendars_events" do
    belongs_to :calendar, Calendar
    belongs_to :user, User
    belongs_to :event, Event

    field :ref_type, :string

    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    params = Map.put(params, if params[:event_id] do :ref_type else "ref_type" end, "ROOT")
    struct
    |> cast(params, [:calendar_id, :user_id, :event_id, :ref_type])
    |> validate_inclusion(:ref_type, @ref_types)
    |> validate_required([:event_id, :ref_type])
    |> Macs.Util.validate_exactly_one_of([:calendar_id, :user_id])
    |> unique_constraint(:notification_unique, name: :calendar_event_unique)
  end

end
