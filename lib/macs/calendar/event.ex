defmodule Macs.Calendar.Event do
  use Ecto.Schema
  import Ecto.Changeset

  alias Macs.Forum.Topic
  alias Macs.Accounts.User
  alias Macs.Calendar.{Calendar, CalendarEvent}
  
  schema "events" do
    field :event_date, :naive_datetime
    field :start_time, :time

    field :title, :string
    field :slug, :string

    field :body, :string

    belongs_to :created_by_user, User

    field :hidden, :boolean
    field :deleted_at, :naive_datetime

    belongs_to :topic, Topic

    many_to_many :calendars, Calendar, join_through: CalendarEvent #"calendars_events"
    many_to_many :user_calendars, User, join_through: "calendars_events", join_keys: [event_id: :id, user_id: :id]

    has_many :user_joins, CalendarEvent, where: [user_id: {:not, nil}]
    
    timestamps()

    # for event new/edit
    field :post_on_frontpage_calendar, :boolean, virtual: true
  end

  @doc false
  def create_event_changeset(event, attrs) do
    # event_date: %{year: "2022", month: "1", day: "22", hour: "0", minute: "0" }

    attrs = Macs.Util.update_proper_date_struct(attrs, :event_date)

    event
    |> cast(attrs, [:title, :event_date, :start_time, :created_by_user_id, :body, :post_on_frontpage_calendar])
    |> validate_required([:title, :event_date, :start_time, :created_by_user_id])
    |> validate_length(:title, min: 10, max: 160)
    |> Macs.Util.put_slug_with_date(:slug, :title, :event_date)
    |> validate_required([:slug])
    |> unique_constraint(:slug)
    |> Macs.Util.validate_is_not_past_date(:event_date)


  end

  def user_can_edit(user, event) do
    (user && event && user.id == event.created_by_user_id) || user.is_master
  end

end
